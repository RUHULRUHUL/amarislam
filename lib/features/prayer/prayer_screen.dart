import 'dart:async';

import 'package:amarislam/app/routes.dart';
import 'package:amarislam/features/prayer/location_card.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Today's times, the countdown to the next prayer and the way to the month
/// and the settings.
class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final PrayerController prayer = Get.find<PrayerController>();
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('prayer_times'.tr),
      actions: [
        IconButton(
          tooltip: 'prayer_settings'.tr,
          onPressed: () => Get.toNamed(Routes.prayerSettings),
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    ),
    body: Obx(() {
      final schedule = prayer.schedule;
      final now = prayer.clock();
      final next = schedule.next(now);
      final today = schedule.forDay(schedule.wallClock(now));
      final colors = context.colors;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const LocationCard(),
          const SizedBox(height: 8),
          Card(
            color: colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: colors.onPrimaryContainer),
                child: Column(
                  children: [
                    Text('next_prayer'.tr),
                    Text(
                      next.key.tr,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'remaining'.trParams({
                        'time': l10n.countdown(next.remaining),
                      }),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final (key, time) in [
                  ('fajr', today.fajr),
                  ('sunrise', today.sunrise),
                  ('dhuhr', today.dhuhr),
                  ('asr', today.asr),
                  ('maghrib', today.maghrib),
                  ('isha', today.isha),
                ])
                  _TimeRow(
                    name: key.tr,
                    time: l10n.time(time),
                    selected: key == next.key && time == next.time,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_view_month_rounded),
              title: Text('monthly_timetable'.tr),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Get.toNamed(Routes.timetable),
            ),
          ),
          const SizedBox(height: 8),
          MethodNote(schedule: schedule),
        ],
      );
    }),
  );
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.name,
    required this.time,
    required this.selected,
  });

  final String name;
  final String time;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 16,
      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
    );
    return ListTile(
      selected: selected,
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(name, style: style),
          Text(time, style: style),
        ],
      ),
    );
  }
}

/// The method in use, so a difference from the local mosque can be understood.
class MethodNote extends StatelessWidget {
  const MethodNote({super.key, required this.schedule});

  final PrayerSchedule schedule;

  @override
  Widget build(BuildContext context) => Text(
    [
      'method_note'.trParams({
        'method': 'method_${schedule.method.name}'.tr,
        'asr': (schedule.hanafiAsr ? 'asr_hanafi' : 'asr_shafi').tr,
      }),
      if (schedule.place.nearPole) 'polar_note'.tr,
    ].join('\n'),
    textAlign: TextAlign.center,
    style: TextStyle(color: context.colors.onSurfaceVariant, fontSize: 12),
  );
}
