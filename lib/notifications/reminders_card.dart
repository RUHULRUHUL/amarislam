import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/notifications/reminder_service.dart';
import 'package:amarislam/notifications/reminder_settings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

/// Turns prayer reminders on or off and picks which prayers and how early.
class RemindersCard extends StatelessWidget {
  const RemindersCard({super.key});

  Future<void> _toggle(BuildContext context, bool on) async {
    final service = Get.find<ReminderService>();
    if (!on) return service.disable();
    // Say why before the system asks.
    if (!await service.gateway.permitted()) {
      if (!context.mounted) return;
      final agreed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('reminder_why_title'.tr),
          content: Text('reminder_why'.tr),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('cancel'.tr),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('reminder_allow'.tr),
            ),
          ],
        ),
      );
      if (agreed != true) return;
    }
    if (await service.enable()) return;
    if (!context.mounted) return;
    // Refused: the app works as before, and a way back is offered.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('reminder_denied'.tr),
        action: SnackBarAction(
          label: 'open_settings'.tr,
          onPressed: openAppSettings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<ReminderSettings>();
    final l10n = Get.find<LocaleController>();
    return Card(
      child: Obx(() {
        final on = settings.enabled.value;
        return Column(
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined),
              title: Text('reminder_enable'.tr),
              subtitle: Text('reminder_enable_hint'.tr),
              value: on,
              onChanged: (v) => _toggle(context, v),
            ),
            if (on) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('reminder_which'.tr),
                ),
              ),
              for (final key in prayerKeys)
                CheckboxListTile(
                  title: Text(key.tr),
                  value: settings.prayers.contains(key),
                  onChanged: (v) => settings.setPrayer(key, v ?? false),
                ),
              ListTile(
                title: Text('reminder_offset'.tr),
                trailing: DropdownButton<int>(
                  value: settings.minutesBefore.value,
                  onChanged: (v) => settings.setMinutesBefore(v ?? 0),
                  items: [
                    for (final m in ReminderSettings.offsets)
                      DropdownMenuItem(
                        value: m,
                        child: Text(
                          m == 0
                              ? 'reminder_at_time'.tr
                              : 'reminder_minutes_before'.trParams({
                                  'minutes': l10n.number(m),
                                }),
                        ),
                      ),
                  ],
                ),
              ),
              SwitchListTile(
                title: Text('reminder_exact'.tr),
                subtitle: Text(
                  settings.exact.value &&
                          !Get.find<ReminderService>().exactGranted.value
                      ? 'reminder_exact_missing'.tr
                      : 'reminder_exact_hint'.tr,
                ),
                value: settings.exact.value,
                onChanged: (v) => Get.find<ReminderService>().setExact(v),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  'reminder_inexact'.tr,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}
