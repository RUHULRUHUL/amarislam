import 'dart:io';

import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:amarislam/features/content/daily_hadith.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

Map<String, dynamic> doc() => {
  'category': 'c',
  'categoryTitle': {'en': 'c'},
  'source': 'hadeethenc',
  'title': {'en': 't'},
  'references': [
    {
      'label': {'en': 'l'},
      'url': 'https://example.com',
    },
  ],
  'reviewStatus': 'pending',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var n = 0;
  late Box<dynamic> box;
  late SyncedHadiths hadiths;
  late DateTime clock;
  late List<String> asked;
  String? published;
  var offline = false;

  setUp(() async {
    box = await Hive.openBox('daily_t${n++}', bytes: Uint8List(0));
    final cache = ContentCache(box);
    await cache.apply(SyncedHadiths.module, [
      for (final id in ['a', 'b', 'c']) RemoteRecord(id, doc()),
    ]);
    hadiths = SyncedHadiths(cache, null);
    clock = DateTime(2026, 1, 1, 8);
    asked = [];
    published = null;
    offline = false;
  });

  DailyHadith daily({bool showPending = true}) => DailyHadith(
    box,
    hadiths,
    showPending: showPending,
    now: () => clock,
    fetch: (day) async {
      asked.add(day);
      if (offline) throw const SocketException('offline');
      return published;
    },
  );

  test('the published hadith is shown and asked for once a day', () async {
    published = 'c';
    final d = daily();
    await d.load();
    expect(d.current.value!.id, 'c');
    clock = clock.add(const Duration(hours: 10));
    await d.load();
    expect(asked, ['20260101']);
  });

  test('offline, cached hadiths take turns and it asks again', () async {
    offline = true;
    final d = daily();
    await d.load();
    expect(d.current.value!.id, 'a');
    clock = clock.add(const Duration(days: 1));
    await d.load();
    expect(d.current.value!.id, 'b');
    expect(asked, ['20260101', '20260102']);
  });

  test('an empty day is asked for again only after a while', () async {
    final d = daily();
    await d.load();
    await d.load();
    expect(asked, hasLength(1));
    published = 'b';
    clock = clock.add(const Duration(hours: 6));
    await d.load();
    expect(d.current.value!.id, 'b');
  });

  test('a hadith that is gone falls back to another', () async {
    published = 'removed';
    final d = daily();
    await d.load();
    expect(d.current.value!.id, 'a');
  });

  test('release builds show no unreviewed hadith', () async {
    final d = daily(showPending: false);
    await d.load();
    expect(d.current.value, isNull);
  });
}
