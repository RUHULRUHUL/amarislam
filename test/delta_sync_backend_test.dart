import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/delta_sync_backend.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/data/sync/sync_meta_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

/// Keeps documents and the removal list the way Firestore would.
class FakeSource implements SyncSource {
  int tick = 0;
  int current = 0;
  final docs = <String, (int, String)>{};
  final removed = <String, int>{};

  void publish(String id, [String title = 't']) {
    docs[id] = (++tick, title);
    current++;
  }

  void unpublish(String id) {
    docs.remove(id);
    removed[id] = ++tick;
    current++;
  }

  @override
  Future<int> version(String module) async => current;

  @override
  Future<List<SyncRow>> removals(
    String module, {
    required SyncPosition? after,
    required int limit,
  }) async => _page(
    [
      for (final e in removed.entries)
        (
          at: (seconds: e.value, nanos: 0, id: 'hadiths_${e.key}'),
          data: <String, dynamic>{'docId': e.key},
        ),
    ],
    after,
    limit,
  );

  @override
  Future<List<SyncRow>> published(
    String module, {
    required SyncPosition? after,
    required int limit,
  }) async => _page(
    [
      for (final e in docs.entries)
        (
          at: (seconds: e.value.$1, nanos: 0, id: e.key),
          data: <String, dynamic>{'title': e.value.$2},
        ),
    ],
    after,
    limit,
  );

  List<SyncRow> _page(List<SyncRow> rows, SyncPosition? after, int limit) {
    rows.sort((a, b) => a.at.seconds.compareTo(b.at.seconds));
    return rows
        .where((r) => after == null || r.at.seconds > after.seconds)
        .take(limit)
        .toList();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const module = 'hadiths';
  var n = 0;
  late FakeSource server;
  late ContentCache cache;
  late SyncEngine engine;

  setUp(() async {
    n++;
    server = FakeSource();
    cache = ContentCache(
      await Hive.openBox('delta_cache$n', bytes: Uint8List(0)),
    );
    engine = SyncEngine(
      backend: DeltaSyncBackend(server),
      meta: SyncMetaStore(
        await Hive.openBox('delta_meta$n', bytes: Uint8List(0)),
      ),
      cache: cache,
      pageSize: 2,
    );
  });

  Future<List<String>> synced() async {
    await engine.sync(module, force: true);
    return cache.readAll(module).keys.toList()..sort();
  }

  test('pages through documents, then removes listed ones', () async {
    for (final id in ['a', 'b', 'c', 'd', 'e']) {
      server.publish(id);
    }
    expect(await synced(), ['a', 'b', 'c', 'd', 'e']);

    server
      ..unpublish('a')
      ..unpublish('b')
      ..unpublish('c')
      ..publish('f');
    expect(await synced(), ['d', 'e', 'f']);
  });

  test('a document published again after removal stays', () async {
    server
      ..publish('a', 'old')
      ..unpublish('a')
      ..publish('a', 'new');
    expect(await synced(), ['a']);
    expect(cache.readAll(module)['a'], {'title': 'new'});

    server.unpublish('a');
    expect(await synced(), isEmpty);
  });
}
