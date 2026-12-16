import 'package:amarislam/localization/app_language.dart';
import 'package:intl/intl.dart';

/// Digit and date rules per locale. Use for interface numbers only; never pass
/// Quran or Hadith text through these.
abstract final class Formatters {
  static const _zeros = {
    DigitStyle.latin: 0x30,
    DigitStyle.bangla: 0x9E6,
    DigitStyle.arabic: 0x660,
  };

  static final _anyDigit = RegExp('[0-9০-৯٠-٩]');

  static DigitStyle resolve(DigitStyle style, AppLanguage language) {
    if (style != DigitStyle.auto) return style;
    return switch (language) {
      AppLanguage.bn => DigitStyle.bangla,
      AppLanguage.ar => DigitStyle.arabic,
      AppLanguage.en => DigitStyle.latin,
    };
  }

  /// Rewrites every Latin, Bangla or Arabic-Indic digit in [text].
  static String digits(String text, DigitStyle style) {
    final zero = _zeros[style]!;
    return text.replaceAllMapped(_anyDigit, (m) {
      final code = m[0]!.codeUnitAt(0);
      final value = code >= 0x9E6
          ? code - 0x9E6
          : code >= 0x660
          ? code - 0x660
          : code - 0x30;
      return String.fromCharCode(zero + value);
    });
  }

  static String time(DateTime t, AppLanguage language, DigitStyle style) =>
      digits(DateFormat('hh:mm a', language.name).format(t), style);

  static String longDate(DateTime t, AppLanguage language, DigitStyle style) =>
      digits(DateFormat('EEEE, d MMMM y', language.name).format(t), style);

  static String monthYear(DateTime t, AppLanguage language, DigitStyle style) =>
      digits(DateFormat('MMMM y', language.name).format(t), style);

  static String countdown(Duration d, DigitStyle style) {
    String two(int n) => n.toString().padLeft(2, '0');
    return digits(
      '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}',
      style,
    );
  }
}
