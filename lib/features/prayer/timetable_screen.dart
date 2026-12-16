import 'package:amarislam/features/prayer/place_label.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/features/prayer/prayer_screen.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Every day of a month. Scrolls both ways, so large text never breaks it.
class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final PrayerController prayer = Get.find<PrayerController>();
  late DateTime _month = () {
    final now = prayer.schedule.wallClock(prayer.clock());
    return DateTime(now.year, now.month);
  }();

  void _move(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('monthly_timetable'.tr)),
    body: Obx(() {
      final schedule = prayer.schedule;
      final today = schedule.wallClock(prayer.clock());
      final days = DateUtils.getDaysInMonth(_month.year, _month.month);
      return ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'previous'.tr,
                onPressed: () => _move(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${l10n.monthYear(_month)}\n${placeLabel(prayer.place.value)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'next'.tr,
                onPressed: () => _move(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 18,
              horizontalMargin: 12,
              dataRowMinHeight: 40,
              dataRowMaxHeight: double.infinity,
              columns: [
                DataColumn(label: Text('date'.tr)),
                for (final key in const [
                  'fajr',
                  'sunrise',
                  'dhuhr',
                  'asr',
                  'maghrib',
                  'isha',
                ])
                  DataColumn(label: Text(key.tr)),
              ],
              rows: [
                for (var d = 1; d <= days; d++)
                  _row(context, schedule, d, today),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: MethodNote(schedule: schedule),
          ),
        ],
      );
    }),
  );

  DataRow _row(
    BuildContext context,
    PrayerSchedule schedule,
    int day,
    DateTime today,
  ) {
    final times = schedule.forDay(DateTime(_month.year, _month.month, day));
    final isToday = DateUtils.isSameDay(times.date, today);
    return DataRow(
      color: isToday
          ? WidgetStatePropertyAll(context.colors.primaryContainer)
          : null,
      cells: [
        DataCell(Text(l10n.number(day))),
        for (final t in [
          times.fajr,
          times.sunrise,
          times.dhuhr,
          times.asr,
          times.maghrib,
          times.isha,
        ])
          DataCell(Text(l10n.time(t))),
      ],
    );
  }
}
