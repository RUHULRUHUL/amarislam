// Settings must survive an app restart.
import 'dart:io';

import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/formatters.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:amarislam/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('amarislam_prefs');
  });

  tearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> start() => HiveHelper().init(path: dir.path);

  test('every setting is restored after a restart', () async {
    await start();
    var prefs = HiveHelper().preferences;
    await prefs.setLanguage(AppLanguage.ar);
    await prefs.setDigits(DigitStyle.bangla);
    await prefs.setThemeMode(ThemeMode.dark);
    await prefs.setAccent(AccentPreset.purple);
    await prefs.setTextScale(1.4);
    await prefs.setArabicScale(1.2);
    await prefs.setShowBangla(false);
    await prefs.setShowEnglish(false);
    await prefs.setBoldText(true);
    await prefs.setReduceMotion(true);
    await prefs.setOnboardingDone();

    await Hive.close();
    await start();
    prefs = HiveHelper().preferences;

    expect(prefs.language, AppLanguage.ar);
    expect(prefs.digits, DigitStyle.bangla);
    expect(prefs.themeMode, ThemeMode.dark);
    expect(prefs.accent, AccentPreset.purple);
    expect(prefs.textScale, 1.4);
    expect(prefs.arabicScale, 1.2);
    expect(prefs.showBangla, isFalse);
    expect(prefs.showEnglish, isFalse);
    expect(prefs.boldText, isTrue);
    expect(prefs.reduceMotion, isTrue);
    expect(prefs.onboardingDone, isTrue);
  });

  test('a fresh install has safe defaults', () async {
    await start();
    final prefs = HiveHelper().preferences;
    expect(prefs.language, isNull);
    expect(prefs.themeMode, ThemeMode.system);
    expect(prefs.accent, AccentPreset.green);
    expect(prefs.textScale, 1);
    expect(prefs.onboardingDone, isFalse);
  });

  test('unknown stored values fall back instead of crashing', () async {
    await start();
    final prefs = HiveHelper().preferences;
    await prefs.box.put('accent', 'neon');
    await prefs.box.put('language', 7);
    await prefs.box.put('textScale', 99);
    expect(prefs.accent, AccentPreset.green);
    expect(prefs.language, isNull);
    expect(prefs.textScale, 1.6);
  });

  test('settings saved by the old app are imported once', () async {
    SharedPreferences.setMockInitialValues({
      'language': 'Bangla',
      'isDarkMode': true,
    });
    await start();
    expect(HiveHelper().preferences.language, AppLanguage.bn);
    expect(HiveHelper().preferences.themeMode, ThemeMode.dark);

    await HiveHelper().preferences.setThemeMode(ThemeMode.light);
    await Hive.close();
    await start();
    expect(HiveHelper().preferences.themeMode, ThemeMode.light);
  });

  test('digits follow the language unless chosen', () {
    String show(DigitStyle style, AppLanguage language) =>
        Formatters.digits('12:05', Formatters.resolve(style, language));

    expect(show(DigitStyle.auto, AppLanguage.en), '12:05');
    expect(show(DigitStyle.auto, AppLanguage.bn), '১২:০৫');
    expect(show(DigitStyle.auto, AppLanguage.ar), '١٢:٠٥');
    expect(show(DigitStyle.latin, AppLanguage.ar), '12:05');
    // Digits already in another script are converted too.
    expect(Formatters.digits('৭৫৬৩', DigitStyle.arabic), '٧٥٦٣');
    expect(Formatters.digits('٧٥', DigitStyle.latin), '75');
  });

  test('device language is used when supported', () {
    expect(AppLanguage.fromDevice(const Locale('ar', 'SA')), AppLanguage.ar);
    expect(AppLanguage.fromDevice(const Locale('fr')), AppLanguage.bn);
    expect(AppLanguage.fromDevice(null), AppLanguage.bn);
  });
}
