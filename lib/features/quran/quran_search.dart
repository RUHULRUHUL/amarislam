import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/formatters.dart';
import 'dart:convert';

final _arabicMarks = RegExp(
  '[ؐ-ًؚ-ٰٟۖ-ۭـ࣓-ࣿ'
  '​-‏]',
);
final _alefForms = RegExp('[آأإٱ]');
final _arabicLetter = RegExp('[ء-يٱ]');
final _banglaLetter = RegExp('[ঀ-৿]');

/// Removes vowel marks and unifies letter forms, so that typing without
/// diacritics still finds the verse. For matching only, never for display.
String normalizeArabic(String text) => text
    .replaceAll(_arabicMarks, '')
    .replaceAll(_alefForms, 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Footnote numbers such as `Lord[4]` sit inside sentences.
final _noteMarker = RegExp(r'\[[\d\u09E6-\u09EF]+\]');

/// For matching translations and names. Bangla ড়, ঢ় and য় can be typed as
/// one or two code points.
String normalizeText(String text) => text
    .toLowerCase()
    .replaceAll(_noteMarker, '')
    .replaceAll('ড়', 'ড়')
    .replaceAll('ঢ়', 'ঢ়')
    .replaceAll('য়', 'য়')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

class SearchHit {
  const SearchHit(this.surah, this.ayah, this.text, {required this.arabic});

  final int surah;
  final int ayah;

  /// The verse in the language that matched.
  final String text;
  final bool arabic;
}

class _Entry {
  const _Entry(
    this.surah,
    this.ayah,
    this.arabic,
    this.arabicKeys,
    this.bangla,
    this.banglaKey,
    this.english,
    this.englishKey,
  );

  final int surah;
  final int ayah;
  final String arabic;

  /// Plain spelling and Uthmani spelling, both normalised.
  final String arabicKeys;
  final String bangla;
  final String banglaKey;
  final String english;
  final String englishKey;
}

class QuranIndex {
  const QuranIndex._(this._entries);

  final List<_Entry> _entries;

  /// [files] are the 114 surah files in order.
  static QuranIndex build(List<String> files) {
    final entries = <_Entry>[];
    for (var s = 0; s < files.length; s++) {
      final rows = json.decode(files[s]) as List;
      for (var a = 0; a < rows.length; a++) {
        final row = rows[a] as Map<String, dynamic>;
        final arabic = row['a'] as String;
        final bangla = row['bn'] as String;
        final english = row['en'] as String;
        entries.add(
          _Entry(
            s + 1,
            a + 1,
            arabic,
            '${normalizeArabic(row['s'] as String)}\n'
            '${normalizeArabic(arabic)}',
            bangla,
            normalizeText(bangla),
            english,
            normalizeText(english),
          ),
        );
      }
    }
    return QuranIndex._(entries);
  }

  int get length => _entries.length;

  /// Searches the language the query is written in. `2:255` jumps to a verse.
  List<SearchHit> search(String query, {int limit = 100}) {
    final reference = RegExp(
      r'^\s*(\d{1,3})\s*:\s*(\d{1,3})\s*$',
    ).firstMatch(Formatters.digits(query, DigitStyle.latin));
    if (reference != null) {
      final surah = int.parse(reference[1]!);
      final ayah = int.parse(reference[2]!);
      return [
        for (final e in _entries)
          if (e.surah == surah && e.ayah == ayah)
            SearchHit(surah, ayah, e.arabic, arabic: true),
      ];
    }

    final isArabic = _arabicLetter.hasMatch(query);
    final isBangla = !isArabic && _banglaLetter.hasMatch(query);
    final needle = isArabic ? normalizeArabic(query) : normalizeText(query);
    if (needle.length < 2) return const [];

    final hits = <SearchHit>[];
    for (final e in _entries) {
      final key = isArabic
          ? e.arabicKeys
          : isBangla
          ? e.banglaKey
          : e.englishKey;
      if (!key.contains(needle)) continue;
      hits.add(
        SearchHit(
          e.surah,
          e.ayah,
          isArabic
              ? e.arabic
              : isBangla
              ? e.bangla
              : e.english,
          arabic: isArabic,
        ),
      );
      if (hits.length == limit) break;
    }
    return hits;
  }
}
