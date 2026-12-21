import 'dart:io';

import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/constants/app_info.dart';
import 'package:amarislam/features/profile/profile_controller.dart';
import 'package:amarislam/features/settings/quran_settings.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_palette.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:amarislam/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shows the Arabic size. Deliberately not translated.
const _arabicSample = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    final theme = Get.find<ThemeController>();

    return Scaffold(
      appBar: AppBar(title: Text('settings'.tr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _ProfileCard(),
          _Section('appearance'.tr, [
            Obx(
              () => _ChoiceTile<AppLanguage>(
                icon: Icons.language_rounded,
                title: 'language'.tr,
                value: l10n.language.value,
                options: AppLanguage.values,
                label: (v) => v.nativeName,
                onChanged: l10n.setLanguage,
              ),
            ),
            Obx(
              () => _ChoiceTile<ThemeMode>(
                icon: Icons.dark_mode_outlined,
                title: 'theme'.tr,
                value: theme.mode.value,
                options: ThemeMode.values,
                label: (v) => 'theme_${v.name}'.tr,
                onChanged: theme.setMode,
              ),
            ),
            Obx(
              () => _ChoiceTile<AccentPreset>(
                icon: Icons.palette_outlined,
                title: 'accent'.tr,
                value: theme.accent.value,
                options: AccentPreset.values,
                label: (v) => 'accent_${v.name}'.tr,
                swatch: (v) => v.seed,
                onChanged: theme.setAccent,
              ),
            ),
            Obx(
              () => _ChoiceTile<DigitStyle>(
                icon: Icons.pin_outlined,
                title: 'digits'.tr,
                value: l10n.digitStyle.value,
                options: DigitStyle.values,
                label: (v) => 'digits_${v.name}'.tr,
                onChanged: l10n.setDigitStyle,
              ),
            ),
            Obx(
              () => _ScaleTile(
                icon: Icons.format_size_rounded,
                title: 'text_size'.tr,
                value: settings.textScale.value,
                onChanged: settings.setTextScale,
              ),
            ),
          ]),
          _Section('reading'.tr, [
            Obx(
              () => _ScaleTile(
                icon: Icons.menu_book_rounded,
                title: 'arabic_size'.tr,
                value: settings.arabicScale.value,
                onChanged: settings.setArabicScale,
                preview: Text(
                  _arabicSample,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.quran,
                    fontSize: 22 * settings.arabicScale.value,
                    height: 1.8,
                  ),
                ),
              ),
            ),
            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.translate_rounded),
                title: Text('show_bangla'.tr),
                value: settings.showBangla.value,
                onChanged: settings.setShowBangla,
              ),
            ),
            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.translate_rounded),
                title: Text('show_english'.tr),
                value: settings.showEnglish.value,
                onChanged: settings.setShowEnglish,
              ),
            ),
          ]),
          _Section('audio_storage'.tr, const [AudioStorageTiles()]),
          _Section('accessibility'.tr, [
            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.format_bold_rounded),
                title: Text('bold_text'.tr),
                value: settings.boldText.value,
                onChanged: settings.setBoldText,
              ),
            ),
            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.animation_rounded),
                title: Text('reduce_motion'.tr),
                value: settings.reduceMotion.value,
                onChanged: settings.setReduceMotion,
              ),
            ),
          ]),
          // The other categories are wired later in Phase 10.
          _Section('notifications'.tr, [
            ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: Text('notify_prayer'.tr),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Get.toNamed(Routes.prayerSettings),
            ),
            for (final key in const [
              'notify_daily',
              'notify_zikr',
              'notify_ramadan',
              'notify_events',
            ])
              SwitchListTile(
                secondary: const Icon(Icons.notifications_none_rounded),
                title: Text(key.tr),
                subtitle: Text('available_later'.tr),
                value: false,
                onChanged: null,
              ),
          ]),
          // Wired in Phase 11.
          _Section('local_data'.tr, [
            ListTile(
              enabled: false,
              leading: const Icon(Icons.storage_rounded),
              title: Text('manage_data'.tr),
              subtitle: Text('available_later'.tr),
            ),
          ]),
          _Section('about_section'.tr, [
            _LinkTile(
              Icons.info_outline_rounded,
              'about'.tr,
              () => _showAbout(context),
            ),
            _LinkTile(
              Icons.menu_book_outlined,
              'quran_sources'.tr,
              () => showQuranSources(context),
            ),
            _LinkTile(
              Icons.policy_outlined,
              'privacy_policy'.tr,
              settings.openPrivacyPolicy,
            ),
            _LinkTile(
              Icons.star_border_rounded,
              'rate_app'.tr,
              settings.rateApp,
            ),
            _LinkTile(
              Icons.share_outlined,
              'invite_friends'.tr,
              settings.shareApp,
            ),
            ListTile(
              leading: const Icon(Icons.tag_rounded),
              title: Text('version'.tr),
              subtitle: Obx(() => Text(l10n.number(AppInfo.version))),
            ),
          ]),
          const SizedBox(height: 24),
          Text(
            'made_for_ummah'.tr,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text('about'.tr),
      content: Text('about_text'.tr),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('ok'.tr),
        ),
      ],
    ),
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileController>();
    return Card(
      child: Obx(() {
        final image = profile.imagePath.value;
        final name = profile.name.value;
        return ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: CircleAvatar(
            radius: 28,
            backgroundColor: context.colors.primaryContainer,
            backgroundImage: image == null ? null : FileImage(File(image)),
            child: image == null
                ? Icon(Icons.person, color: context.colors.onPrimaryContainer)
                : null,
          ),
          title: Text(name.isEmpty ? 'your_profile'.tr : name),
          subtitle: Text('edit_profile'.tr),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.nameSetScreen),
        );
      }),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 20, 8, 8),
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: context.colors.primary,
          ),
        ),
      ),
      Card(child: Column(children: children)),
    ],
  );
}

class _LinkTile extends StatelessWidget {
  const _LinkTile(this.icon, this.title, this.onTap);

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class _ChoiceTile<T> extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.label,
    required this.onChanged,
    this.swatch,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<T> options;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final Color Function(T)? swatch;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(label(value)),
    trailing: const Icon(Icons.chevron_right),
    onTap: () async {
      final picked = await showDialog<T>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(title),
          children: [
            for (final option in options)
              ListTile(
                leading: swatch == null
                    ? null
                    : CircleAvatar(
                        radius: 12,
                        backgroundColor: swatch!(option),
                      ),
                title: Text(label(option)),
                selected: option == value,
                trailing: option == value ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      );
      if (picked != null) onChanged(picked);
    },
  );
}

class _ScaleTile extends StatelessWidget {
  const _ScaleTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.preview,
  });

  final IconData icon;
  final String title;
  final double value;
  final ValueChanged<double> onChanged;
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    final percent = '${l10n.number((value * 100).round())}%';
    return Column(
      children: [
        ListTile(
          leading: Icon(icon),
          title: Text(title),
          trailing: Text(percent),
        ),
        Slider(
          min: Preferences.minScale,
          max: Preferences.maxScale,
          divisions: 15,
          value: value,
          label: percent,
          onChanged: onChanged,
        ),
        if (preview != null)
          Padding(padding: const EdgeInsets.all(12), child: preview),
      ],
    );
  }
}
