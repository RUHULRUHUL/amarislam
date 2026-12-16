import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/formatters.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Current language and digit style, persisted in Hive. Changing either takes
/// effect immediately.
class LocaleController extends GetxController {
  LocaleController(this._prefs);

  final Preferences _prefs;

  late final language =
      (_prefs.language ?? AppLanguage.fromDevice(Get.deviceLocale)).obs;
  late final digitStyle = _prefs.digits.obs;

  Future<void> setLanguage(AppLanguage value) async {
    Get.locale = value.locale;
    language.value = value;
    _rebuildAll();
    await _prefs.setLanguage(value);
  }

  Future<void> setDigitStyle(DigitStyle value) async {
    digitStyle.value = value;
    _rebuildAll();
    await _prefs.setDigits(value);
  }

  /// `.tr` and number formatting do not register as dependencies, so every
  /// open screen is marked for rebuild. State and navigation are kept.
  void _rebuildAll() {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      void mark(Element element) {
        element.markNeedsBuild();
        element.visitChildren(mark);
      }

      binding.rootElement?.visitChildren(mark);
    });
    binding.ensureVisualUpdate();
  }

  DigitStyle get resolvedDigits =>
      Formatters.resolve(digitStyle.value, language.value);

  String number(Object value) => Formatters.digits('$value', resolvedDigits);

  String time(DateTime t) => Formatters.time(t, language.value, resolvedDigits);

  String longDate(DateTime t) =>
      Formatters.longDate(t, language.value, resolvedDigits);

  String monthYear(DateTime t) =>
      Formatters.monthYear(t, language.value, resolvedDigits);

  String countdown(Duration d) => Formatters.countdown(d, resolvedDigits);
}

/// Shorthand used by widgets.
LocaleController get l10n => Get.find<LocaleController>();
