import 'dart:async';
import 'dart:io';

import 'package:amarislam/core/result.dart';
import 'package:amarislam/data/sync/backoff.dart';
import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/data/sync/sync_meta_store.dart';
import 'package:amarislam/data/sync/sync_usage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

/// A server holding a change log; the cursor is the position in that log.
class FakeBackend implements SyncBackend {
  int version = 0;
  final log = <RemoteRecord>[];
  int versionReads = 0;
  final deltaCursors = <String?>[];
  bool offline = false;

  /// When set, delta requests wait for it.
  Completer<void>? hold;

  /// Fail the delta request with this 1-based number.
  int? failOnPage;

  void publish(String id, [String title = 't']) {
    version++;
    log.add(RemoteRecord(id, {'title': title}));
  }

  void unpublish(String id) {
    version++;
    log.add(RemoteRecord.removed(id));
  }

  @override
  Future<int> fetchVersion(String module) async {
    versionReads++;
    if (offline) throw const SocketException('offline');
    return version;
  }

  @override
  Future<DeltaPage> fetchDelta(
    String module, {
    required String? cursor,
    required int limit,
  }) async {
    deltaCursors.add(cursor);
    await hold?.future;
    if (deltaCursors.length == failOnPage) {
      throw const SocketException('dropped');
    }
    final from = cursor == null ? 0 : int.parse(cursor);
    final records = log.skip(from).take(limit).toList();
    final end = from + records.length;
    return DeltaPage(
      records: records,
      cursor: records.isEmpty ? null : '$end',
      hasMore: end < log.length,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const module = 'hadiths';
  var n = 0;
  late FakeBackend server;
  late SyncMetaStore meta;
  late ContentCache cache;
  late DateTime clock;
  late SyncEngine engine;
  late Box<dynamic> cacheBox;
  late SyncUsageStore usage;

  setUp(() async {
    n++;
    server = FakeBackend();
    final metaBox = await Hive.openBox('engine_meta$n', bytes: Uint8List(0));
    meta = SyncMetaStore(metaBox);
    usage = SyncUsageStore(metaBox);
    cacheBox = await Hive.openBox('engine_cache$n', bytes: Uint8List(0));
    cache = ContentCache(cacheBox);
    clock = DateTime(2026, 1, 1);
    engine = SyncEngine(
      backend: server,
      meta: meta,
      cache: cache,
      usage: usage,
      pageSize: 2,
      ttl: const Duration(hours: 6),
      backoff: BackoffPolicy(jitter: () => 0),
      now: () => clock,
    );
  });

  void wait(Duration d) => clock = clock.add(d);
  Iterable<String> ids() => cache.readAll(module).keys;

  test('first sync fetches every page and records the version', () async {
    for (final id in ['a', 'b', 'c']) {
      server.publish(id);
    }
    final out = await engine.sync(module);
    expect((out as SyncUpdated).changed, 3);
    expect(ids(), unorderedEquals(['a', 'b', 'c']));
    expect(server.deltaCursors, [null, '2']);
    expect(meta.read(module).version, 3);
    expect(meta.read(module).deltaCursor, '3');
  });

  test('no request at all before the next check is due', () async {
    server.publish('a');
    await engine.sync(module);
    wait(const Duration(hours: 5));
    expect(await engine.sync(module), isA<SyncNotDue>());
    expect(server.versionReads, 1);
  });

  test('same version makes no collection query', () async {
    server.publish('a');
    await engine.sync(module);
    server.deltaCursors.clear();
    wait(const Duration(hours: 6));
    expect(await engine.sync(module), isA<SyncUnchanged>());
    expect(server.deltaCursors, isEmpty);
    expect(await engine.sync(module), isA<SyncNotDue>());
  });

  test('a changed version fetches only the delta', () async {
    server
      ..publish('a', 'old')
      ..publish('b');
    await engine.sync(module);
    server.deltaCursors.clear();
    server.publish('a', 'new');
    wait(const Duration(hours: 6));

    final out = await engine.sync(module);
    expect((out as SyncUpdated).changed, 1);
    expect(server.deltaCursors, ['2']);
    expect(cache.readAll(module)['a'], {'title': 'new'});
    expect(ids(), hasLength(2));
  });

  test('a failure mid-way leaves cache and version untouched', () async {
    server.publish('a', 'old');
    await engine.sync(module);
    for (final id in ['b', 'c', 'd']) {
      server.publish(id);
    }
    server.deltaCursors.clear();
    server.failOnPage = 2;
    wait(const Duration(hours: 6));

    final out = await engine.sync(module);
    expect((out as SyncFailed).failure.type, FailureType.offline);
    expect(ids(), ['a']);
    expect(meta.read(module).version, 1);
    expect(meta.read(module).deltaCursor, '1');

    server.failOnPage = null;
    wait(const Duration(minutes: 1));
    expect(await engine.sync(module), isA<SyncUpdated>());
    expect(ids(), hasLength(4));
  });

  test('retries back off, then reset after a success', () async {
    server
      ..publish('a')
      ..offline = true;
    await engine.sync(module);
    // jitter 0 gives half the window: 30 s, then 1 min.
    wait(const Duration(seconds: 29));
    expect(await engine.sync(module), isA<SyncNotDue>());
    wait(const Duration(seconds: 1));
    expect(await engine.sync(module), isA<SyncFailed>());
    expect(meta.read(module).failureCount, 2);
    wait(const Duration(seconds: 59));
    expect(await engine.sync(module), isA<SyncNotDue>());

    server.offline = false;
    wait(const Duration(seconds: 1));
    expect(await engine.sync(module), isA<SyncUpdated>());
    expect(meta.read(module).failureCount, 0);
  });

  test('force retries without waiting', () async {
    server
      ..publish('a')
      ..offline = true;
    await engine.sync(module);
    server.offline = false;
    expect(await engine.sync(module, force: true), isA<SyncUpdated>());
  });

  test('unpublished records are removed locally', () async {
    server
      ..publish('a')
      ..publish('b');
    await engine.sync(module);
    server.unpublish('a');
    wait(const Duration(hours: 6));
    await engine.sync(module);
    expect(ids(), ['b']);
  });

  test('concurrent calls share one sync', () async {
    server.publish('a');
    await Future.wait([engine.sync(module), engine.sync(module)]);
    expect(server.versionReads, 1);
    expect(server.deltaCursors, hasLength(1));
  });

  test('clearing the cache keeps other data and downloads again', () async {
    server.publish('a');
    await engine.sync(module);
    await cacheBox.put('unrelated', 'keep');

    await engine.clearCache();
    expect(ids(), isEmpty);
    expect(meta.read(module).neverSynced, isTrue);
    expect(cacheBox.get('unrelated'), 'keep');
    expect(usage.read(module).reads, 2);

    expect(await engine.sync(module), isA<SyncUpdated>());
    expect(ids(), ['a']);
  });

  test('a sync running during a clear writes nothing back', () async {
    server.publish('a');
    await engine.sync(module);
    server
      ..publish('b')
      ..hold = Completer<void>();
    wait(const Duration(hours: 6));

    final running = engine.sync(module);
    await pumpEventQueue();
    await engine.clearCache();
    server.hold!.complete();

    expect(await running, isA<SyncDiscarded>());
    expect(ids(), isEmpty);
    expect(meta.read(module).neverSynced, isTrue);
  });

  test('over the size limit, the oldest other module is dropped', () async {
    final small = SyncEngine(
      backend: server,
      meta: meta,
      cache: cache,
      maxCacheBytes: 20,
      now: () => clock,
    );
    server.publish('a');
    await small.sync('quizzes');
    wait(const Duration(minutes: 1));
    await small.sync(module);

    expect(cache.readAll('quizzes'), isEmpty);
    expect(meta.read('quizzes').neverSynced, isTrue);
    expect(ids(), ['a']);
  });

  test('reads and bytes are counted per module', () async {
    server.publish('a');
    await engine.sync(module);
    wait(const Duration(hours: 6));
    await engine.sync(module);

    // Version + one document, then a version check.
    expect(usage.read(module).reads, 3);
    expect(usage.read(module).bytes, '{"title":"t"}'.length);
    expect(usage.read('quizzes').reads, 0);
  });

  test('a phone clock moved back does not block checks', () async {
    server.publish('a');
    await engine.sync(module);
    wait(const Duration(days: -30));
    expect(await engine.sync(module), isA<SyncUnchanged>());
  });
}
