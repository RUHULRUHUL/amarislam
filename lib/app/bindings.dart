import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/features/home/home_controller.dart';
import 'package:amarislam/features/profile/profile_controller.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:amarislam/theme/theme_controller.dart';
import 'package:get/get.dart';

class DependencyInjection extends Bindings {
  @override
  void dependencies() {
    registerSettings(HiveHelper().preferences);
    Get.put(ConnectivityService(), permanent: true);
    Get.put(ProfileController(), permanent: true);
    // fenix: recreate after GetX disposes them along with a route.
    Get.lazyPut(() => HomeController(), fenix: true);
    Get.lazyPut(() => QuranController(), fenix: true);
  }

  /// Language, theme and settings. Needed before the first frame.
  static void registerSettings(Preferences prefs) {
    Get.put(prefs, permanent: true);
    Get.put(LocaleController(prefs), permanent: true);
    Get.put(ThemeController(prefs), permanent: true);
    Get.put(SettingsController(prefs), permanent: true);
  }
}
