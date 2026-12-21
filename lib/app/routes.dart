import 'package:amarislam/app/coming_soon_screen.dart';
import 'package:amarislam/app/route_screens.dart';
import 'package:amarislam/app/shell_screen.dart';
import 'package:amarislam/features/calendar/calendar_screen.dart';
import 'package:amarislam/features/games/letters_screen.dart';
import 'package:amarislam/features/games/letter_quiz_screen.dart';
import 'package:amarislam/features/hadith/hadith_controller.dart';
import 'package:amarislam/features/hadith/hadith_screen.dart';
import 'package:amarislam/features/quiz/quiz_screen.dart';
import 'package:amarislam/features/onboarding/onboarding_screen.dart';
import 'package:amarislam/features/profile/enter_name_screen.dart';
import 'package:amarislam/features/prayer/prayer_screen.dart';
import 'package:amarislam/features/prayer/prayer_settings_screen.dart';
import 'package:amarislam/features/prayer/timetable_screen.dart';
import 'package:amarislam/features/profile/profile_screen.dart';
import 'package:amarislam/features/qibla/qibla_screen.dart';
import 'package:amarislam/features/quran/quran_screen.dart';
import 'package:amarislam/features/quran/quran_search_screen.dart';
import 'package:amarislam/features/ramadan/ramadan_screen.dart';
import 'package:amarislam/features/settings/settings_screen.dart';
import 'package:amarislam/features/splash/splash_screen.dart';
import 'package:amarislam/features/tasbih/tasbih_screen.dart';
import 'package:get/get.dart';

/// Every screen that can be linked to has a named route. Items are addressed
/// by path parameters, so notification links (Phase 10) can use them as is.
class Routes {
  static const String splashScreen = '/splashScreen';
  static const String onbordingScreen = '/onbordingScreen';
  static const String nameSetScreen = '/nameSetScreen';
  static const String profileSetScreen = '/profileSetScreen';
  static const String bottomNavScreen = '/bottomNavScreen';
  static const String settingScreen = '/settingScreen';
  static const String qiblaScreen = '/qiblaScreen';
  static const String tasbihScreen = '/tasbih';
  static const String hadithScreen = '/hadith';
  static const String quranScreen = '/quran';
  static const String surah = '/quran/:surah';
  static const String hadithCategory = '/hadith/category/:categoryId';
  static const String notFound = '/coming-soon';

  static const String quranSearch = '/quran-search';
  static const String prayer = '/prayer';
  static const String prayerSettings = '/prayer/settings';
  static const String timetable = '/prayer/timetable';
  static const String calendar = '/calendar';
  static const String letters = '/learn/letters';
  static const String lettersQuiz = '/learn/letters/quiz';
  static const String ramadan = '/ramadan';
  static const String quiz = '/quiz';
  static const String video = '/videos/:video';
  static const String content = '/content/:module';
  static const String contentItem = '/content/:module/:item';

  static String surahPath(int number, {int? ayah}) =>
      ayah == null ? '/quran/$number' : '/quran/$number?ayah=$ayah';
  static String hadithCategoryPath(String id) => '/hadith/category/$id';
  static String videoPath(String id) => '/videos/$id';
  static String contentPath(String module) => '/content/$module';
  static String contentItemPath(String module, String item) =>
      '/content/$module/$item';

  static final GetPage<dynamic> unknown = GetPage(
    name: notFound,
    page: () => const ComingSoonScreen(),
  );

  static final List<GetPage<dynamic>> pages = [
    GetPage(name: splashScreen, page: () => const SplashScreen()),
    GetPage(name: onbordingScreen, page: () => const OnboardingScreen()),
    GetPage(name: bottomNavScreen, page: () => const BottomNavScreen()),
    GetPage(name: nameSetScreen, page: () => const EnterNameScreen()),
    GetPage(name: profileSetScreen, page: () => const ProfileScreen()),
    GetPage(name: settingScreen, page: () => const SettingsScreen()),
    GetPage(name: qiblaScreen, page: () => const QiblaScreen()),
    GetPage(name: tasbihScreen, page: () => const TasbihScreen()),
    GetPage(name: hadithScreen, page: () => const HadithScreen()),
    GetPage(name: quranScreen, page: () => const QuranScreen()),
    GetPage(name: prayer, page: () => const PrayerScreen()),
    GetPage(name: prayerSettings, page: () => const PrayerSettingsScreen()),
    GetPage(name: timetable, page: () => const TimetableScreen()),
    GetPage(name: calendar, page: () => const CalendarScreen()),
    GetPage(name: letters, page: () => const LettersScreen()),
    GetPage(name: lettersQuiz, page: () => const LetterQuizScreen()),
    GetPage(name: ramadan, page: () => const RamadanScreen()),
    GetPage(name: quiz, page: () => const QuizScreen()),
    GetPage(name: video, page: () => const VideoRouteScreen()),
    GetPage(name: surah, page: () => const SurahRouteScreen()),
    GetPage(name: content, page: () => const ContentRouteScreen()),
    GetPage(name: contentItem, page: () => const ContentRouteScreen()),
    GetPage(
      name: quranSearch,
      page: () => QuranSearchScreen(
        initialQuery: Get.arguments is String ? Get.arguments as String : '',
      ),
    ),
    GetPage(
      name: hadithCategory,
      page: () => const HadithCategoryRouteScreen(),
      binding: BindingsBuilder(() {
        Get.put(HadithController());
      }),
    ),
  ];
}
