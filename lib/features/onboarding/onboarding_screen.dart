import 'package:amarislam/app/routes.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:amarislam/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// First launch: language and theme only. Permissions are asked later, by the
/// feature that needs them.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  static const _themeIcons = {
    ThemeMode.system: Icons.brightness_auto_rounded,
    ThemeMode.light: Icons.light_mode_rounded,
    ThemeMode.dark: Icons.dark_mode_rounded,
  };

  Future<void> _finish() async {
    final prefs = Get.find<Preferences>();
    // Keep the shown language even if the user did not tap it.
    await prefs.setLanguage(l10n.language.value);
    await prefs.setOnboardingDone();
    Get.offAllNamed(Routes.bottomNavScreen);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeController>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Icon(
                    Icons.mosque_rounded,
                    size: 72,
                    color: context.colors.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'onboarding_title'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'onboarding_subtitle'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  _Heading('language'.tr),
                  Obx(
                    () => Column(
                      children: [
                        for (final language in AppLanguage.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                title: Text(
                                  language.nativeName,
                                  // Arabic strokes are too thin at 16.
                                  style: const TextStyle(fontSize: 20),
                                ),
                                selected: l10n.language.value == language,
                                trailing: Icon(
                                  l10n.language.value == language
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                ),
                                onTap: () => l10n.setLanguage(language),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Heading('theme'.tr),
                  Obx(
                    () => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in _themeIcons.entries)
                          ChoiceChip(
                            avatar: Icon(entry.value, size: 18),
                            showCheckmark: false,
                            label: Text('theme_${entry.key.name}'.tr),
                            selected: theme.mode.value == entry.key,
                            onSelected: (_) => theme.setMode(entry.key),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _finish,
                  child: Text('get_started'.tr),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}
