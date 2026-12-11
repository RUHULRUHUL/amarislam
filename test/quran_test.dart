// Quran data, search, reading storage, sharing and the audio cache.
import 'dart:io';

import 'package:amarislam/features/quran/audio/audio_cache.dart';
import 'package:amarislam/features/quran/audio/quran_audio.dart';
import 'package:amarislam/features/quran/ayah_share.dart';
import 'package:amarislam/features/quran/models/bookmark_model.dart';
import 'package:amarislam/features/quran/quran_repository.dart';
import 'package:amarislam/features/quran/quran_search.dart';
import 'package:amarislam/features/quran/reading_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  final repository = QuranRepository(load: (p) => File(p).readAsString());

  group('repository', () {
    test('numbers ayahs through the whole Quran', () async {
      expect((await repository.ayahs(1)).first.number, 1);
      expect((await repository.ayahs(2)).first.number, 8);
      expect((await repository.ayahs(114)).last.number, 6236);
    });

    test('assigns the 30 Juz at their boundaries', () async {
      final meta = await repository.meta();
      expect(meta.juzStarts, hasLength(30));
      final baqara = await repository.ayahs(2);
      expect(baqara[140].juz, 1);
      expect(baqara[141].juz, 2);
      expect((await repository.ayahs(114)).last.juz, 30);
    });

    test('names every source with a link', () async {
      final sources = (await repository.meta()).sources;
      expect(sources['arabic']!.url, 'https://tanzil.net');
      for (final key in ['bn', 'en']) {
        expect(sources[key]!.url, contains('quranenc.com'));
        expect(sources[key]!.version, isNotEmpty);
      }
    });
  });

  group('search', () {
    late QuranIndex index;
    setUpAll(() async => index = await repository.searchIndex());

    List<String> refs(String query) => [
      for (final h in index.search(query, limit: 300)) '${h.surah}:${h.ayah}',
    ];

    test('covers every ayah', () => expect(index.length, 6236));

    test('Arabic without vowel marks finds the verse', () {
      expect(refs('الحمد لله رب العالمين'), contains('1:2'));
    });

    test('Arabic with vowel marks finds the same verse', () async {
      final verse = (await repository.ayahs(1))[1].textArabic;
      expect(refs(verse), contains('1:2'));
      expect(refs('ٱلْحَمْدُ لِلَّهِ'), contains('1:2'));
    });

    test('plain and hamza spellings of alef match each other', () {
      expect(refs('اياك نعبد'), contains('1:5'));
      expect(refs('إياك نعبد'), contains('1:5'));
    });

    test('Bangla and English translations are searched', () {
      expect(refs('পরম করুণাময়'), contains('1:1'));
      expect(refs('lord of the worlds'), contains('1:2'));
    });

    test('a reference jumps to the verse', () {
      expect(refs('2:255'), ['2:255']);
      // Bangla and Arabic digits, as the app itself shows them.
      expect(refs('২:২৫৫'), ['2:255']);
      expect(refs('٢:٢٥٥'), ['2:255']);
      expect(refs('2:999'), isEmpty);
    });

    test('too short a query returns nothing', () {
      expect(index.search('a'), isEmpty);
      expect(index.search('   '), isEmpty);
    });
  });

  test('shared text keeps the Arabic exactly and names the sources', () async {
    final ayah = (await repository.ayahs(2))[254];
    final text = ayahShareText(
      ayah,
      surahName: 'Al-Baqarah',
      meta: await repository.meta(),
      bangla: false,
      english: true,
    );
    expect(text, startsWith('${ayah.textArabic}\n\n'));
    expect(text, contains(ayah.textEnglish));
    expect(text, isNot(contains(ayah.textBangla)));
    expect(text, contains('Al-Baqarah 2:255'));
    expect(text, contains('QuranEnc.com v'));
    expect(text, contains('Tanzil.net'));
  });

  group('reading store', () {
    late Directory dir;
    var now = DateTime(2026, 12, 11, 10);

    Future<ReadingStore> open() async => ReadingStore(
      progress: await Hive.openBox('progress'),
      misc: await Hive.openBox('misc'),
      bookmarks: await Hive.openBox<Bookmark>('bookmarks'),
      clock: () => now,
    );

    setUp(() {
      now = DateTime(2026, 12, 11, 10);
      dir = Directory.systemTemp.createTempSync('amarislam_reading');
      Hive.init(dir.path);
      if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(BookmarkAdapter());
    });
    tearDown(() async {
      await Hive.close();
      dir.deleteSync(recursive: true);
    });

    test('everything is still there after a restart', () async {
      var store = await open();
      await store.saveLastRead(18, 46);
      await store.toggleBookmark(2, 'Al-Baqarah', 255);
      await store.toggleFavourite(36);
      await store.setDailyGoal(10);
      await store.markRead(18, 47, [2186, 2187]);

      await Hive.close();
      store = await open();

      expect(store.lastRead, (18, 46));
      expect(store.isBookmarked(2, 255), isTrue);
      expect(store.favourites, [36]);
      expect(store.dailyGoal, 10);
      expect(store.readToday, 2);
      expect(store.furthest(18), 47);
    });

    test('bookmark and favourite toggle off again', () async {
      final store = await open();
      await store.toggleBookmark(1, 'Al-Fatihah', 5);
      await store.toggleBookmark(1, 'Al-Fatihah', 5);
      await store.toggleFavourite(1);
      await store.toggleFavourite(1);
      expect(store.bookmarks, isEmpty);
      expect(store.favourites, isEmpty);
    });

    test('a verse counts once a day and the count restarts', () async {
      final store = await open();
      await store.markRead(1, 3, [1, 2, 3]);
      await store.markRead(1, 3, [2, 3]);
      expect(store.readToday, 3);

      now = DateTime(2026, 12, 12, 1);
      expect(store.readToday, 0);
      await store.markRead(1, 1, [1]);
      expect(store.readToday, 1);
      expect(store.furthest(1), 3);
    });
  });

  group('audio cache', () {
    late Directory dir;
    late AudioCache cache;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('amarislam_audio');
      cache = AudioCache(() async => dir);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<File> add(int ayah, int hour) async {
      final file = await cache.fileFor(ayah);
      await file.writeAsBytes(List.filled(1000, 0));
      await file.setLastModified(DateTime(2026, 1, 1, hour));
      return file;
    }

    test('deletes the least recently used files first', () async {
      final oldest = await add(1, 1);
      final middle = await add(2, 2);
      final newest = await add(3, 3);
      await cache.touch(oldest, DateTime(2026, 1, 1, 4));

      await cache.trim(2000);

      expect(oldest.existsSync(), isTrue);
      expect(middle.existsSync(), isFalse);
      expect(newest.existsSync(), isTrue);
      expect(await cache.sizeBytes(), 2000);
    });

    test('never deletes the verse being played', () async {
      final playing = await add(1, 1);
      final other = await add(2, 2);
      await cache.trim(1000, keep: 1);
      expect(playing.existsSync(), isTrue);
      expect(other.existsSync(), isFalse);
    });

    test('clear removes everything', () async {
      await add(1, 1);
      await cache.clear();
      expect(await cache.sizeBytes(), 0);
    });
  });

  test('repeat cycles through off, ayah and surah', () {
    expect(RepeatSetting.off.next, RepeatSetting.ayah);
    expect(RepeatSetting.ayah.next, RepeatSetting.surah);
    expect(RepeatSetting.surah.next, RepeatSetting.off);
    expect(RepeatSetting.ayah.loopMode, LoopMode.one);
    expect(RepeatSetting.surah.loopMode, LoopMode.all);
  });
}
