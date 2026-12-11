/// Bundled fonts (see `assets/fonts/`, SIL Open Font License).
abstract final class AppFonts {
  /// Quran and other Arabic religious text.
  static const quran = 'Amiri';
  static const bangla = 'HindSiliguri';
  static const latin = 'Poppins';

  static String primaryFor(String languageCode) => switch (languageCode) {
    'bn' => bangla,
    'ar' => quran,
    _ => latin,
  };

  /// Covers mixed Arabic, Bangla and English text in one line.
  static List<String> fallbackFor(String languageCode) =>
      [latin, bangla, quran]..remove(primaryFor(languageCode));
}
