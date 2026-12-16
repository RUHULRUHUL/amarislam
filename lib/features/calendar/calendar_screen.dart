import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/calendar/event_sheet.dart';
import 'package:amarislam/features/calendar/hijri_date.dart';
import 'package:amarislam/features/calendar/islamic_events.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// A Hijri month with the Gregorian dates beside it, and the important days.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final SettingsController settings = Get.find<SettingsController>();
  final PrayerController prayer = Get.find<PrayerController>();
  late final Future<List<IslamicEvent>> _events = IslamicEvent.load();

  /// Months away from the current one.
  int _shift = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('cat_calendar'.tr)),
    body: FutureBuilder<List<IslamicEvent>>(
      future: _events,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const ErrorStateView();
        final events = snapshot.data;
        if (events == null) return const LoadingView();
        return Obx(() => _body(events));
      },
    ),
  );

  Widget _body(List<IslamicEvent> events) {
    final offset = settings.hijriOffset.value;
    final now = prayer.schedule.wallClock(prayer.clock());
    final today = HijriDate.of(now, offset: offset);
    final month = today.monthStart(_shift);
    final upcoming = [
      for (final e in events) (event: e, date: e.nextAfter(today)),
    ]..sort((a, b) => _order(a.date).compareTo(_order(b.date)));

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          hijriLong(today),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(l10n.longDate(now), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton(
              tooltip: 'previous'.tr,
              onPressed: month.year <= HijriDate.firstYear
                  ? null
                  : () => setState(() => _shift--),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${month.monthKey.tr} ${l10n.number(month.year)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              tooltip: 'next'.tr,
              onPressed: month.year >= HijriDate.lastYear
                  ? null
                  : () => setState(() => _shift++),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        _MonthGrid(month: month, today: today, offset: offset, events: events),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.nightlight_round),
            title: Text('moon_adjust'.tr),
            subtitle: Text('moon_adjust_hint'.tr),
            trailing: DropdownButton<int>(
              value: offset,
              onChanged: (v) => settings.setHijriOffset(v!),
              items: [
                for (var d = -2; d <= 2; d++)
                  DropdownMenuItem(
                    value: d,
                    child: Text(l10n.number(d > 0 ? '+$d' : '$d')),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Text(
            'important_dates'.tr,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        for (final item in upcoming)
          Card(
            child: ListTile(
              title: Text(eventText(item.event.title)),
              subtitle: Text(
                '${hijriLong(item.date)}\n'
                '${l10n.longDate(item.date.toGregorian(offset: offset))}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showEvent(context, item.event),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'hijri_caveat'.tr,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  int _order(HijriDate d) => d.year * 10000 + d.month * 100 + d.day;
}

String hijriLong(HijriDate d) =>
    '${l10n.number(d.day)} ${d.monthKey.tr} ${l10n.number(d.year)}';

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.offset,
    required this.events,
  });

  final HijriDate month;
  final HijriDate today;
  final int offset;
  final List<IslamicEvent> events;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final days = HijriDate.daysIn(month.year, month.month);
    final first = month.toGregorian(offset: offset);
    // The week starts on Saturday.
    final lead = (first.weekday + 1) % 7;
    final cells = lead + days;

    Widget cell(int index) {
      final day = index - lead + 1;
      if (day < 1 || day > days) return const SizedBox();
      final date = HijriDate(month.year, month.month, day);
      final event = events.firstWhereOrNull((e) => e.on(date));
      final isToday = date == today;
      final gregorian = DateTime(first.year, first.month, first.day + day - 1);
      return InkWell(
        onTap: event == null ? null : () => showEvent(context, event),
        child: Container(
          margin: const EdgeInsets.all(1),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: isToday
                ? colors.primary
                : event != null
                ? colors.primaryContainer
                : null,
            borderRadius: BorderRadius.circular(8),
          ),
          // Shrinks rather than overflows at large text sizes.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DefaultTextStyle.merge(
              style: TextStyle(
                color: isToday
                    ? colors.onPrimary
                    : event != null
                    ? colors.onPrimaryContainer
                    : colors.onSurface,
              ),
              child: Column(
                children: [
                  Text(
                    l10n.number(day),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    l10n.number(gregorian.day),
                    style: const TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            for (final d in const [6, 7, 1, 2, 3, 4, 5])
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'weekday_$d'.tr,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
        for (var row = 0; row * 7 < cells; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: cell(row * 7 + col)),
            ],
          ),
      ],
    );
  }
}
