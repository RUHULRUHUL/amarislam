import 'package:adhan/adhan.dart';
import 'package:amarislam/features/prayer/location_card.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/notifications/reminder_settings.dart';
import 'package:amarislam/notifications/reminders_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Location, calculation method, Asr rule and minute corrections.
class PrayerSettingsScreen extends StatelessWidget {
  const PrayerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prayer = Get.find<PrayerController>();
    return Scaffold(
      appBar: AppBar(title: Text('prayer_settings'.tr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const LocationCard(),
          const SizedBox(height: 8),
          if (Get.isRegistered<ReminderSettings>()) const RemindersCard(),
          Card(
            child: Obx(
              () => ListTile(
                leading: const Icon(Icons.calculate_outlined),
                title: Text('calc_method'.tr),
                subtitle: Text(
                  prayer.methodChoice.value == null
                      ? 'method_auto'.trParams({
                          'method': 'method_${prayer.method.name}'.tr,
                        })
                      : 'method_${prayer.method.name}'.tr,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _chooseMethod(context, prayer),
              ),
            ),
          ),
          Card(
            child: Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.wb_twilight_rounded),
                title: Text('asr_hanafi'.tr),
                subtitle: Text('asr_hint'.tr),
                value: prayer.hanafiAsr,
                onChanged: prayer.setHanafiAsr,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
            child: Obx(() {
              final city = prayer.adjustmentCity;
              return Text(
                '${'adjustments_hint'.tr} '
                '${city == null ? 'adjustments_elsewhere'.tr : 'adjustments_for'.trParams({'city': city.nameIn(l10n.language.value.name)})}',
              );
            }),
          ),
          Card(
            child: Obx(
              () => Column(
                children: [
                  for (final key in prayerKeys)
                    _Adjustment(
                      name: key.tr,
                      minutes: prayer.adjustments[key] ?? 0,
                      onChanged: (v) => prayer.setAdjustment(key, v),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseMethod(
    BuildContext context,
    PrayerController prayer,
  ) async {
    // A record, so that "automatic" differs from closing the dialog.
    final picked = await showDialog<({CalculationMethod? method})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('calc_method'.tr),
        children: [
          ListTile(
            title: Text('method_automatic'.tr),
            selected: prayer.methodChoice.value == null,
            onTap: () => Navigator.pop(context, (method: null)),
          ),
          for (final method in prayerMethods)
            ListTile(
              title: Text('method_${method.name}'.tr),
              selected: method == prayer.methodChoice.value,
              onTap: () => Navigator.pop(context, (method: method)),
            ),
        ],
      ),
    );
    if (picked == null) return;
    final method = picked.method;
    method == null
        ? await prayer.followRegion()
        : await prayer.setMethod(method);
  }
}

class _Adjustment extends StatelessWidget {
  const _Adjustment({
    required this.name,
    required this.minutes,
    required this.onChanged,
  });

  final String name;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final sign = minutes > 0 ? '+' : '';
    return ListTile(
      title: Text(name),
      subtitle: Text(
        'minutes'.trParams({'count': '$sign${l10n.number(minutes)}'}),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'decrease'.tr,
            onPressed: () => onChanged(minutes - 1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          IconButton(
            tooltip: 'increase'.tr,
            onPressed: () => onChanged(minutes + 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}
