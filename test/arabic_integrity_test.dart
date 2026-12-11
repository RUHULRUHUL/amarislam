// Fails if any Arabic text in the bundled JSON changes.
// Update test/fixtures/arabic_integrity.json only after a reviewed data change.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

dynamic _read(String path) => json.decode(File(path).readAsStringSync());

Map<String, Object> _digest(Iterable<dynamic> texts) => {
  'count': texts.length,
  'sha256': sha256.convert(utf8.encode(texts.join('\n'))).toString(),
};

void main() {
  final fixture =
      _read('test/fixtures/arabic_integrity.json') as Map<String, dynamic>;

  List<dynamic> surah(int n) => _read('assets/quran/$n.json') as List;

  test('all 6236 Arabic ayahs are unchanged from the Tanzil text', () {
    expect({
      for (var n = 1; n <= 114; n++) '$n': _digest(surah(n).map((a) => a['a'])),
    }, fixture['quran']);
  });

  test('every surah has the ayah count listed in surahs.json', () {
    final list = _read('assets/json/surahs.json') as List;
    expect([
      for (var n = 1; n <= 114; n++) surah(n).length,
    ], list.map((s) => s['numberOfAyahs']));
    expect(
      list.fold<int>(0, (sum, s) => sum + (s['numberOfAyahs'] as int)),
      6236,
    );
  });

  test('Quran ayahs contain only Arabic characters', () {
    final foreign = RegExp('[^\u0600-\u06FF\u08A0-\u08FF ]');
    expect([
      for (var n = 1; n <= 114; n++)
        for (final (i, a) in surah(n).indexed)
          if (foreign.hasMatch(a['a'] as String)) '$n:${i + 1}',
    ], isEmpty);
  });

  test('every ayah has a Bangla and an English translation', () {
    expect([
      for (var n = 1; n <= 114; n++)
        for (final (i, a) in surah(n).indexed)
          if ((a['bn'] as String).isEmpty || (a['en'] as String).isEmpty)
            '$n:${i + 1}',
    ], isEmpty);
  });

  test('surahs.json lists 114 surahs with unchanged Arabic names', () {
    final surahs = _read('assets/json/surahs.json') as List;
    expect(surahs.map((s) => s['number']), List.generate(114, (i) => i + 1));
    expect({
      'nameArabic': _digest(surahs.map((s) => s['nameArabic'])),
    }, fixture['surahs.json']);
  });

  test('useful_hadiths.json Arabic text is unchanged', () {
    final data = _read('assets/json/useful_hadiths.json') as Map;
    expect({
      for (final e in data.entries)
        e.key: _digest((e.value as List).map((h) => h['arabic'])),
    }, fixture['useful_hadiths.json']);
  });
}
