import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/app_translations.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:amarislam/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.home});

  /// Tests pass a screen here instead of starting at the splash route.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: ScreenUtilInit(
        designSize: const Size(640, 960),
        minTextAdapt: true,
        builder: (context, child) => Obx(_app),
      ),
    );
  }

  Widget _app() {
    final language = l10n.language.value;
    // Read so that changing the number style rebuilds the app.
    l10n.digitStyle.value;
    final theme = Get.find<ThemeController>();
    final settings = Get.find<SettingsController>();
    final accent = theme.accent.value;
    final textScale = settings.textScale.value;
    final boldText = settings.boldText.value;
    final reduceMotion = settings.reduceMotion.value;

    ThemeData themeFor(Brightness brightness) => AppTheme.build(
      accent: accent,
      brightness: brightness,
      languageCode: language.name,
    );

    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (_) => 'app_name'.tr,
      translations: AppTranslations(),
      locale: language.locale,
      fallbackLocale: AppLanguage.en.locale,
      supportedLocales: [for (final l in AppLanguage.values) l.locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // GetX replaces its locale with the device's when the system language
      // changes. The user's choice wins.
      localeListResolutionCallback: (_, _) => Get.locale = language.locale,
      theme: themeFor(Brightness.light),
      darkTheme: themeFor(Brightness.dark),
      themeMode: theme.mode.value,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final system = media.textScaler.scale(14) / 14;
        return MediaQuery(
          data: media.copyWith(
            // The app setting multiplies the system one, up to 2x.
            textScaler: TextScaler.linear((system * textScale).clamp(0.8, 2.0)),
            boldText: media.boldText || boldText,
            disableAnimations: media.disableAnimations || reduceMotion,
          ),
          child: child!,
        );
      },
      home: home,
      initialRoute: home == null ? Routes.splashScreen : null,
      getPages: Routes.pages,
      unknownRoute: Routes.unknown,
    );
  }
}
