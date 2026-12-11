import 'package:amarislam/features/quran/models/ayah_model.dart';
import 'package:amarislam/features/quran/quran_repository.dart';

/// Plain text for sharing or copying one verse. The Arabic is exactly as
/// stored. Translations keep their footnotes and name their publisher and
/// version, as the publisher's terms require.
String ayahShareText(
  Ayah ayah, {
  required String surahName,
  required QuranMeta meta,
  required bool bangla,
  required bool english,
}) {
  String credit(String key) {
    final source = meta.sources[key]!;
    return '— ${source.name}, QuranEnc.com v${source.version}';
  }

  return [
    ayah.textArabic,
    if (bangla)
      [
        ayah.textBangla,
        if (ayah.noteBangla.isNotEmpty) ayah.noteBangla,
        credit('bn'),
      ].join('\n'),
    if (english)
      [
        ayah.textEnglish,
        if (ayah.noteEnglish.isNotEmpty) ayah.noteEnglish,
        credit('en'),
      ].join('\n'),
    '$surahName ${ayah.surah}:${ayah.numberInSurah}\n'
        'Quran text: Tanzil.net',
  ].join('\n\n');
}
