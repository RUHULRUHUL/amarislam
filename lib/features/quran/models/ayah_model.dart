/// One verse. All text is exactly as published by the sources.
class Ayah {
  const Ayah({
    required this.number,
    required this.surah,
    required this.numberInSurah,
    required this.juz,
    required this.textArabic,
    required this.searchArabic,
    required this.textBangla,
    required this.textEnglish,
    this.noteBangla = '',
    this.noteEnglish = '',
  });

  /// Position in the whole Quran, 1 to 6236. The audio files use it.
  final int number;
  final int surah;
  final int numberInSurah;
  final int juz;

  /// Uthmani text (Tanzil). Shown, copied and shared; never changed.
  final String textArabic;

  /// Tanzil's plain spelling without vowel marks. Used only for search.
  final String searchArabic;

  final String textBangla;
  final String textEnglish;

  /// Translator's footnotes. The publisher requires them to be kept.
  final String noteBangla;
  final String noteEnglish;
}
