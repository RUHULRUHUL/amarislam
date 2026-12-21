// Cross-cutting accessibility rules of the plan: 48dp touch targets, a
// TalkBack label on everything tappable, and readable text contrast.
import 'package:amarislam/app/shell_screen.dart';
import 'package:amarislam/features/explore/explore_screen.dart';
import 'package:amarislam/features/explore/video_screen.dart';
import 'package:amarislam/features/more/more_screen.dart';
import 'package:amarislam/features/onboarding/onboarding_screen.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_screen.dart';
import 'package:amarislam/features/quran/quran_search_screen.dart';
import 'package:amarislam/features/quran/surah_detail_screen.dart';
import 'package:amarislam/features/settings/settings_screen.dart';
import 'package:amarislam/features/tasbih/tasbih_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

final _surah = Surah(
  number: 1,
  nameArabic: 'الفاتحة',
  nameBangla: 'আল-ফাতিহা',
  nameEnglish: 'Al-Fatihah',
  revelationType: 'Makki',
  numberOfAyahs: 7,
  searchKeywords: const [],
);

final Map<String, Widget Function()> _screens = {
  'onboarding': () => const OnboardingScreen(),
  'home': () => const BottomNavScreen(),
  'quran': () => const QuranScreen(),
  'surah': () => SurahDetailScreen(surah: _surah),
  'quran search': () => const QuranSearchScreen(),
  'explore': () => const ExploreScreen(),
  'video': () => const VideoScreen(id: 'a'),
  'more': () => const MoreScreen(),
  'settings': () => const SettingsScreen(),
  'tasbih': () => const TasbihScreen(),
};

void main() {
  useAppStorage();

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    for (final screen in _screens.entries) {
      testWidgets('${screen.key} is accessible in ${theme.name}', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpScreen(
          tester,
          screen.value(),
          theme: theme,
          size: const Size(390, 844),
          videos: sampleVideos,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
        await closeApp(tester);
      });
    }
  }
}
