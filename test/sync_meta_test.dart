import 'package:amarislam/data/sync/sync_meta.dart';
import 'package:amarislam/data/sync/sync_meta_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var n = 0;
  Future<SyncMetaStore> newStore() async =>
      SyncMetaStore(await Hive.openBox('sync_t${n++}', bytes: Uint8List(0)));

  group('SyncMeta model', () {
    test('empty means never synced and a check is due', () {
      const m = SyncMeta.empty;
      expect(m.version, 0);
      expect(m.neverSynced, isTrue);
      expect(m.isCheckDue(DateTime(2026)), isTrue);
    });

    test('isCheckDue respects the nextCheckAt gate', () {
      final gate = DateTime(2026, 1, 1, 12);
      final m = SyncMeta(version: 3, nextCheckAt: gate);
      expect(m.isCheckDue(gate.subtract(const Duration(seconds: 1))), isFalse);
      expect(m.isCheckDue(gate), isTrue); // not before == due
      expect(m.isCheckDue(gate.add(const Duration(seconds: 1))), isTrue);
    });

    test('copyWith can clear the delta cursor explicitly', () {
      final m = SyncMeta(version: 2, deltaCursor: 'abc');
      expect(m.copyWith(version: 3).deltaCursor, 'abc');
      expect(m.copyWith(clearDeltaCursor: true).deltaCursor, isNull);
    });

    test('round-trips through a map with epoch-millis times', () {
      final m = SyncMeta(
        version: 7,
        lastSyncAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        nextCheckAt: DateTime.fromMillisecondsSinceEpoch(1700000600000),
        deltaCursor: 'page-2',
      );
      final back = SyncMeta.fromMap(m.toMap());
      expect(back, m);
      expect(m.toMap()['lastSyncAt'], 1700000000000);
    });

    test('fromMap tolerates missing and wrong-typed fields', () {
      expect(SyncMeta.fromMap({}), SyncMeta.empty);
      final m = SyncMeta.fromMap({'version': 'oops', 'lastSyncAt': 'nope'});
      expect(m.version, 0);
      expect(m.lastSyncAt, isNull);
    });
  });

  group('SyncMetaStore', () {
    test('reads empty for an unknown module', () async {
      final s = await newStore();
      expect(s.read('hadiths'), SyncMeta.empty);
      expect(s.isCheckDue('hadiths', DateTime(2026)), isTrue);
    });

    test('writes and reads back per module, isolated by key', () async {
      final s = await newStore();
      await s.write('hadiths', const SyncMeta(version: 5));
      await s.write('quizzes', const SyncMeta(version: 2));
      expect(s.read('hadiths').version, 5);
      expect(s.read('quizzes').version, 2);
      expect(SyncMetaStore.keyFor('hadiths'), 'sync_meta:hadiths');
    });

    test('clear forgets one module only', () async {
      final s = await newStore();
      await s.write('hadiths', const SyncMeta(version: 5));
      await s.write('quizzes', const SyncMeta(version: 2));
      await s.clear('hadiths');
      expect(s.read('hadiths'), SyncMeta.empty);
      expect(s.read('quizzes').version, 2);
    });

    test('corrupt stored value falls back to empty', () async {
      final box = await Hive.openBox('sync_corrupt', bytes: Uint8List(0));
      await box.put(SyncMetaStore.keyFor('hadiths'), 'not a map');
      expect(SyncMetaStore(box).read('hadiths'), SyncMeta.empty);
    });
  });
}
