import 'dart:convert';

import 'package:amarislam/features/quran/models/ayah_model.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_search.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where a text came from, shown to the user as the licences require.
class QuranSource {
  const QuranSource({
    required this.name,
    required this.url,
    this.version,
    this.license,
  });

  factory QuranSource.fromJson(Map<String, dynamic> json) => QuranSource(
    name: json['name'] as String,
    url: json['url'] as String,
    version: json['version'] as String?,
    license: json['license'] as String?,
  );

  final String name;
  final String url;
  final String? version;
  final String? license;
}

class QuranMeta {
  const QuranMeta({required this.juzStarts, required this.sources});

  /// First verse of each of the 30 Juz, as (surah, ayah).
  final List<(int, int)> juzStarts;

  /// Keys: `arabic`, `bn`, `en`.
  final Map<String, QuranSource> sources;

  int juzOf(int surah, int ayah) {
    for (var i = juzStarts.length - 1; i >= 0; i--) {
      final (s, a) = juzStarts[i];
      if (surah > s || (surah == s && ayah >= a)) return i + 1;
    }
    return 1;
  }
}

typedef AssetLoader = Future<String> Function(String path);

/// The bundled Quran: one file per surah, read only when needed.
class QuranRepository {
  QuranRepository({AssetLoader? load}) : _load = load ?? rootBundle.loadString;

  final AssetLoader _load;

  List<Surah>? _surahs;
  QuranMeta? _meta;
  final Map<int, List<Ayah>> _ayahs = {};
  Future<QuranIndex>? _index;

  Future<List<Surah>> surahs() async => _surahs ??= [
    for (final item
        in json.decode(await _load('assets/json/surahs.json')) as List)
      Surah.fromJson(item as Map<String, dynamic>),
  ];

  Future<QuranMeta> meta() async {
    if (_meta != null) return _meta!;
    final data =
        json.decode(await _load('assets/quran/meta.json'))
            as Map<String, dynamic>;
    return _meta = QuranMeta(
      juzStarts: [
        for (final j in data['juz'] as List) (j[0] as int, j[1] as int),
      ],
      sources: {
        for (final e in (data['sources'] as Map<String, dynamic>).entries)
          e.key: QuranSource.fromJson(e.value as Map<String, dynamic>),
      },
    );
  }

  Future<List<Ayah>> ayahs(int surahNumber) async {
    final cached = _ayahs[surahNumber];
    if (cached != null) return cached;
    final all = await surahs();
    final meta = await this.meta();
    final before = all
        .take(surahNumber - 1)
        .fold<int>(0, (sum, s) => sum + s.numberOfAyahs);
    final rows =
        json.decode(await _load('assets/quran/$surahNumber.json')) as List;
    return _ayahs[surahNumber] = [
      for (var i = 0; i < rows.length; i++)
        Ayah(
          number: before + i + 1,
          surah: surahNumber,
          numberInSurah: i + 1,
          juz: meta.juzOf(surahNumber, i + 1),
          textArabic: rows[i]['a'] as String,
          searchArabic: rows[i]['s'] as String,
          textBangla: rows[i]['bn'] as String,
          textEnglish: rows[i]['en'] as String,
          noteBangla: rows[i]['bnNote'] as String? ?? '',
          noteEnglish: rows[i]['enNote'] as String? ?? '',
        ),
    ];
  }

  /// Built on the first search, off the main thread, then kept.
  Future<QuranIndex> searchIndex() => _index ??= _buildIndex();

  Future<QuranIndex> _buildIndex() async {
    try {
      final files = [
        for (var n = 1; n <= 114; n++) await _load('assets/quran/$n.json'),
      ];
      return await compute(QuranIndex.build, files);
    } catch (_) {
      _index = null; // Let the next search try again.
      rethrow;
    }
  }
}
