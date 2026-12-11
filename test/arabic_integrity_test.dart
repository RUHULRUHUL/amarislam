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

  test('quran.json Arabic ayahs are unchanged', () {
    final surahs = _read('assets/json/quran.json') as List;
    expect({
      for (final s in surahs)
        '${s['number']}': _digest(
          (s['ayahs'] as List).map((a) => a['textArabic']),
        ),
    }, fixture['quran.json']);
  });

  test('quran.json Arabic ayahs contain only Arabic characters', () {
    final surahs = _read('assets/json/quran.json') as List;
    final foreign = RegExp(r'[^؀-ۿ ]');
    expect([
      for (final s in surahs)
        for (final a in s['ayahs'] as List)
          if (foreign.hasMatch(a['textArabic'] as String))
            '${s['number']}:${a['numberInSurah']}',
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
