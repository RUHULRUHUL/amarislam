import 'dart:io';

import 'package:amarislam/features/quran/models/bookmark_model.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:amarislam/storage/migration_runner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('amarislam_hive');
  });

  tearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  test('data survives closing and reopening storage', () async {
    await HiveHelper().init(path: dir.path);
    await HiveHelper().addBookmark(
      Bookmark(
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        ayahNumber: 4,
        timestamp: DateTime(2026),
      ),
    );
    await HiveHelper().saveLastRead(1, 4);
    await HiveHelper().cacheBox.put('key', 'value');
    await Hive.close();

    await HiveHelper().init(path: dir.path);
    expect(HiveHelper().isBookmarked(1, 4), isTrue);
    expect(HiveHelper().getLastRead(), {'surah': 1, 'ayah': 4});
    expect(HiveHelper().cacheBox.get('key'), 'value');
    expect(HiveHelper().schemaVersion, HiveHelper.migrations.last.version);
  });

  test('data written before schema versioning is kept', () async {
    Hive.init(dir.path);
    final old = await Hive.openBox('miscBox');
    await old.put('lastReadSurah', 2);
    await old.put('lastReadAyah', 3);
    await Hive.close();

    await HiveHelper().init(path: dir.path);
    expect(HiveHelper().getLastRead(), {'surah': 2, 'ayah': 3});
    expect(HiveHelper().schemaVersion, HiveHelper.migrations.last.version);
  });

  group('migration runner', () {
    late Box<dynamic> meta;
    final ran = <int>[];
    Migration step(int v) => Migration(v, () async => ran.add(v));

    setUp(() async {
      ran.clear();
      Hive.init(dir.path);
      meta = await Hive.openBox('meta');
    });

    test('runs pending steps in version order, once', () async {
      final runner = MigrationRunner(
        meta: meta,
        migrations: [step(3), step(1), step(2)],
      );
      expect(await runner.run(), 3);
      expect(await runner.run(), 3);
      expect(ran, [1, 2, 3]);
    });

    for (final from in [0, 1, 2]) {
      test('upgrades from version $from', () async {
        await meta.put(MigrationRunner.versionKey, from);
        await MigrationRunner(
          meta: meta,
          migrations: [step(1), step(2), step(3)],
        ).run();
        expect(ran, [1, 2, 3].where((v) => v > from));
      });
    }

    test('keeps the last good version when a step fails', () async {
      final runner = MigrationRunner(
        meta: meta,
        migrations: [step(1), Migration(2, () async => throw StateError('x'))],
      );
      await expectLater(runner.run(), throwsStateError);
      expect(meta.get(MigrationRunner.versionKey), 1);
    });

    test('never moves a newer version backwards', () async {
      await meta.put(MigrationRunner.versionKey, 9);
      expect(await MigrationRunner(meta: meta, migrations: [step(1)]).run(), 9);
      expect(ran, isEmpty);
    });
  });
}
