import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Reading controls, over the text so the effect is visible at once.
Future<void> showReadingSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const ReadingSheet(),
    );

class ReadingSheet extends StatelessWidget {
  const ReadingSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Obx(
          () => ListView(
            shrinkWrap: true,
            children: [
              _label(
                'arabic_size'.tr,
                '${l10n.number((settings.arabicScale.value * 100).round())}%',
              ),
              Slider(
                min: Preferences.minScale,
                max: Preferences.maxScale,
                divisions: 15,
                value: settings.arabicScale.value,
                onChanged: settings.setArabicScale,
              ),
              _label(
                'line_spacing'.tr,
                l10n.number(settings.lineSpacing.value.toStringAsFixed(1)),
              ),
              Slider(
                min: Preferences.minLineSpacing,
                max: Preferences.maxLineSpacing,
                divisions: 12,
                value: settings.lineSpacing.value,
                onChanged: settings.setLineSpacing,
              ),
              SwitchListTile(
                title: Text('show_bangla'.tr),
                value: settings.showBangla.value,
                onChanged: settings.setShowBangla,
              ),
              SwitchListTile(
                title: Text('show_english'.tr),
                value: settings.showEnglish.value,
                onChanged: settings.setShowEnglish,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String title, String value) =>
      ListTile(title: Text(title), trailing: Text(value));
}
