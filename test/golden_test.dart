// Screenshots of key screens in en/bn/ar, light and dark.
// Regenerate after an intended design change:
//   flutter test test/golden_test.dart --update-goldens
// Text renders slightly differently per operating system, so the images are
// compared on Windows only; elsewhere the screens are still built.
import 'dart:io';

import 'package:amarislam/app/shell_screen.dart';
import 'package:amarislam/features/onboarding/onboarding_screen.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_screen.dart';
import 'package:amarislam/features/quran/surah_detail_screen.dart';
import 'package:amarislam/features/settings/settings_screen.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

final Map<String, Widget Function()> _screens = {
  'onboarding': () => const OnboardingScreen(),
  'home': () => const BottomNavScreen(),
  'quran': () => const QuranScreen(),
  'surah': () => SurahDetailScreen(
    surah: Surah(
      number: 1,
      nameArabic: 'الفاتحة',
      nameBangla: 'আল-ফাতিহা',
      nameEnglish: 'Al-Fatihah',
      revelationType: 'Makki',
      numberOfAyahs: 7,
      searchKeywords: const [],
    ),
  ),
  'settings': () => const SettingsScreen(),
};

void main() {
  useAppStorage();

  for (final screen in _screens.entries) {
    for (final language in AppLanguage.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        final name = '${screen.key}_${language.name}_${theme.name}';
        testWidgets(name, (tester) async {
          await pumpScreen(
            tester,
            screen.value(),
            language: language,
            theme: theme,
            size: const Size(390, 844),
          );
          if (Platform.isWindows) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/$name.png'),
            );
          }
          await closeApp(tester);
        });
      }
    }
  }
}
