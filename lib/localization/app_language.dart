import 'dart:ui';

/// Supported languages. [nativeName] is shown in its own script on purpose, so
/// it is never translated.
enum AppLanguage {
  bn(Locale('bn'), 'বাংলা'),
  en(Locale('en'), 'English'),
  ar(Locale('ar'), 'العربية');

  const AppLanguage(this.locale, this.nativeName);

  final Locale locale;
  final String nativeName;

  /// The device language when supported, otherwise Bangla.
  static AppLanguage fromDevice(Locale? device) => values.firstWhere(
    (l) => l.name == device?.languageCode,
    orElse: () => bn,
  );
}

/// Which numerals the interface shows. [auto] follows the language.
enum DigitStyle { auto, latin, bangla, arabic }
