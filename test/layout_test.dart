// Every screen, in every language, at large text sizes, on a small phone.
// Flutter fails a test by itself when a layout overflows.
import 'package:amarislam/app/coming_soon_screen.dart';
import 'package:amarislam/app/shell_screen.dart';
import 'package:amarislam/features/calendar/calendar_screen.dart';
import 'package:amarislam/features/explore/explore_screen.dart';
import 'package:amarislam/features/explore/video_screen.dart';
import 'package:amarislam/features/prayer/prayer_screen.dart';
import 'package:amarislam/features/prayer/prayer_settings_screen.dart';
import 'package:amarislam/features/prayer/timetable_screen.dart';
import 'package:amarislam/features/ramadan/ramadan_screen.dart';
import 'package:amarislam/features/hadith/hadith_controller.dart';
import 'package:amarislam/features/hadith/hadith_detail_screen.dart';
import 'package:amarislam/features/hadith/hadith_list_screen.dart';
import 'package:amarislam/features/hadith/hadith_screen.dart';
import 'package:amarislam/features/hadith/models/hadith_model.dart';
import 'package:amarislam/features/games/letters_controller.dart';
import 'package:amarislam/features/games/letters_screen.dart';
import 'package:amarislam/features/games/letter_quiz_screen.dart';
import 'package:amarislam/features/learn/learn_screen.dart';
import 'package:amarislam/features/more/more_screen.dart';
import 'package:amarislam/features/onboarding/onboarding_screen.dart';
import 'package:amarislam/features/profile/enter_name_screen.dart';
import 'package:amarislam/features/profile/profile_screen.dart';
import 'package:amarislam/features/qibla/qibla_screen.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_screen.dart';
import 'package:amarislam/features/quran/quran_search_screen.dart';
import 'package:amarislam/features/quran/widgets/reading_sheet.dart';
import 'package:amarislam/features/quran/surah_detail_screen.dart';
import 'package:amarislam/features/settings/settings_screen.dart';
import 'package:amarislam/features/tasbih/tasbih_screen.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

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

final _hadith = HadithModel(
  id: 1,
  arabic: 'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ',
  bangla: 'নিশ্চয়ই সকল কাজ নিয়তের উপর নির্ভরশীল।',
  reference: 'সহীহ বুখারী, ১',
  narrator: 'উমর ইবনুল খাত্তাব (রা.)',
  explanation: 'নিয়ত শুদ্ধ হওয়া জরুরি।',
);

/// Screens that expect a controller made by the screen before them.
Widget _withHadith(Widget Function() build) => Builder(
  builder: (_) {
    Get.put(HadithController());
    return build();
  },
);

final Map<String, Widget Function()> _screens = {
  'onboarding': () => const OnboardingScreen(),
  'home': () => const BottomNavScreen(),
  'quran': () => const QuranScreen(),
  'surah': () => SurahDetailScreen(surah: _surah),
  'surah at ayah': () => SurahDetailScreen(surah: _surah, initialAyah: 5),
  'quran search': () => const QuranSearchScreen(),
  'reading controls': () => const Scaffold(body: ReadingSheet()),
  'explore': () => const ExploreScreen(),
  'video': () => const VideoScreen(id: 'a'),
  'learn': () => const LearnScreen(),
  'more': () => const MoreScreen(),
  'settings': () => const SettingsScreen(),
  'tasbih': () => const TasbihScreen(),
  'letters': () => const LettersScreen(),
  'letter quiz': () => Builder(
    builder: (_) {
      Get.find<LettersController>().startPractice();
      return const LetterQuizScreen();
    },
  ),
  'qibla': () => const QiblaScreen(),
  'prayer': () => const PrayerScreen(),
  'prayer settings': () => const PrayerSettingsScreen(),
  'timetable': () => const TimetableScreen(),
  'calendar': () => const CalendarScreen(),
  'ramadan': () => const RamadanScreen(),
  'hadith': () => const HadithScreen(),
  'hadith list': () => _withHadith(
    () => const HadithListScreen(categoryId: 'iman', title: 'ঈমান ও বিশ্বাস'),
  ),
  'hadith detail': () => _withHadith(() => HadithDetailScreen(hadith: _hadith)),
  'name': () => const EnterNameScreen(),
  'profile image': () => const ProfileScreen(),
  'coming soon': () => const ComingSoonScreen(),
};

/// Scrolls to the end so lazily built items are laid out too.
Future<void> _scrollThrough(WidgetTester tester) async {
  final vertical = find.byWidgetPredicate(
    (w) =>
        w is Scrollable &&
        axisDirectionToAxis(w.axisDirection) == Axis.vertical,
  );
  if (vertical.evaluate().isEmpty) return;
  for (var i = 0; i < 12; i++) {
    await tester.drag(
      vertical.first,
      const Offset(0, -450),
      warnIfMissed: false,
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  useAppStorage();

  for (final language in AppLanguage.values) {
    for (final scale in [1.3, 2.0]) {
      for (final screen in _screens.entries) {
        testWidgets(
          '${screen.key} fits in ${language.name} at ${scale}x text',
          (tester) async {
            await pumpScreen(
              tester,
              screen.value(),
              language: language,
              systemTextScale: scale,
              videos: sampleVideos,
            );
            expect(
              Directionality.of(tester.element(find.byType(Scaffold).first)),
              language == AppLanguage.ar
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            await _scrollThrough(tester);
            expect(tester.takeException(), isNull);
            await closeApp(tester);
          },
        );
      }
    }
  }
}
