// Language and theme change on screen without a restart.
import 'dart:convert';
import 'dart:io';

import 'package:amarislam/app/shell_screen.dart';
import 'package:amarislam/features/onboarding/onboarding_screen.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/surah_detail_screen.dart';
import 'package:amarislam/features/settings/settings_screen.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/theme/app_palette.dart';
import 'package:amarislam/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/app_harness.dart';

BuildContext _context(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).last);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  useAppStorage();

  testWidgets('settings: language switches to Arabic right to left', (
    tester,
  ) async {
    final prefs = await pumpScreen(tester, const SettingsScreen());
    expect(find.text('Settings'), findsOneWidget);

    await _tap(tester, find.text('Language'));
    await _tap(tester, find.text('العربية'));

    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(Directionality.of(_context(tester)), TextDirection.rtl);
    expect(prefs.language, AppLanguage.ar);
    await closeApp(tester);
  });

  testWidgets('settings: theme and accent apply immediately', (tester) async {
    final prefs = await pumpScreen(tester, const SettingsScreen());
    expect(Theme.of(_context(tester)).brightness, Brightness.light);

    await _tap(tester, find.text('Theme'));
    await _tap(tester, find.text('Dark'));
    expect(Theme.of(_context(tester)).brightness, Brightness.dark);
    expect(prefs.themeMode, ThemeMode.dark);

    final before = Theme.of(_context(tester)).colorScheme.primary;
    await _tap(tester, find.text('Accent colour'));
    await _tap(tester, find.text('Purple'));
    expect(Theme.of(_context(tester)).colorScheme.primary, isNot(before));
    expect(prefs.accent, AccentPreset.purple);
    await closeApp(tester);
  });

  testWidgets('settings: number style changes the digits', (tester) async {
    await pumpScreen(tester, const SettingsScreen());
    expect(find.text('100%'), findsWidgets);

    await _tap(tester, find.text('Number style'));
    await _tap(tester, find.text('Bangla (১২৩)'));
    expect(find.text('১০০%'), findsWidgets);
    await closeApp(tester);
  });

  testWidgets('every open tab follows a language change', (tester) async {
    await pumpScreen(tester, const BottomNavScreen());
    expect(find.text('Next prayer'), findsOneWidget);

    await _tap(tester, find.text('More'));
    await _tap(tester, find.text('Settings'));
    await _tap(tester, find.text('Language'));
    await _tap(tester, find.text('বাংলা'));
    await _tap(tester, find.byType(BackButton));

    expect(find.text('আরও'), findsWidgets);
    await _tap(tester, find.text('হোম'));
    expect(find.text('পরবর্তী নামাজ'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('onboarding offers only language and theme, and saves them', (
    tester,
  ) async {
    final prefs = await pumpScreen(tester, const OnboardingScreen());
    expect(find.byType(TextField), findsNothing);

    await _tap(tester, find.text('বাংলা'));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'ডার্ক'));
    expect(find.text('আমার ইসলামে স্বাগতম'), findsOneWidget);
    expect(Get.find<ThemeController>().mode.value, ThemeMode.dark);

    await tester.tap(find.text('শুরু করুন'));
    await settle(tester);
    expect(prefs.onboardingDone, isTrue);
    expect(prefs.language, AppLanguage.bn);
    expect(find.byType(BottomNavScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a device language change does not override the choice', (
    tester,
  ) async {
    await pumpScreen(tester, const SettingsScreen(), language: AppLanguage.ar);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    // What GetX does when the system language changes.
    Get.locale = const Locale('en', 'US');
    final resolved = app.localeListResolutionCallback!(const [
      Locale('en', 'US'),
    ], app.supportedLocales);

    expect(resolved, AppLanguage.ar.locale);
    expect(Get.locale, AppLanguage.ar.locale);
    await closeApp(tester);
  });

  for (final language in AppLanguage.values) {
    testWidgets('Quran Arabic is unaltered in ${language.name}', (
      tester,
    ) async {
      final data = json.decode(
        File('assets/json/quran.json').readAsStringSync(),
      );
      final stored = data[0]['ayahs'][0]['textArabic'] as String;

      await pumpScreen(
        tester,
        SurahDetailScreen(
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
        language: language,
      );

      final shown = tester.widget<Text>(find.text(stored));
      expect(shown.textDirection, TextDirection.rtl);
      await closeApp(tester);
    });
  }

  testWidgets('reading preferences hide a translation', (tester) async {
    final prefs = await pumpScreen(tester, const SettingsScreen());
    final english = find.widgetWithText(
      SwitchListTile,
      'Show English translation',
    );
    await tester.scrollUntilVisible(english, 200);
    await tester.ensureVisible(english);
    await tester.pumpAndSettle();
    await _tap(tester, english);
    expect(prefs.showEnglish, isFalse);
    await closeApp(tester);
  });
}
