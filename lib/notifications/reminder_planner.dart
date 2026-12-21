import 'package:amarislam/features/prayer/prayer_schedule.dart';

/// One notification to show at a real moment.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.prayer,
    required this.at,
    required this.minutesBefore,
  });

  /// Same prayer on the same day always gets the same id, so scheduling again
  /// replaces a notification instead of adding a second one.
  final int id;
  final String prayer;

  /// The moment to notify, in UTC.
  final DateTime at;

  /// 0 when it is for the prayer time itself.
  final int minutesBefore;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.at == at &&
      other.minutesBefore == minutesBefore;

  @override
  int get hashCode => Object.hash(id, at, minutesBefore);
}

/// Ids below this belong to prayer reminders. Other categories use higher
/// ranges, so one category never cancels another.
const prayerIdLimit = 1000000;

/// How many days ahead reminders are kept scheduled.
const reminderWindowDays = 14;

/// The reminders to have scheduled from [now] for [reminderWindowDays] days,
/// for the chosen [prayers]. Past moments are left out.
List<PlannedReminder> planPrayerReminders(
  PrayerSchedule schedule,
  DateTime now, {
  required Set<String> prayers,
  int minutesBefore = 0,
  int days = reminderWindowDays,
}) {
  final here = schedule.wallClock(now);
  final end = now.toUtc().add(Duration(days: days));
  final out = <PlannedReminder>[];
  // One day back, because a place east of here may already be on the next day.
  for (var offset = -1; offset <= days + 1; offset++) {
    final day = DateTime(here.year, here.month, here.day + offset);
    final times = schedule.forDay(day);
    final dayNumber = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(2000)).inDays;
    for (final entry in times.prayers.entries) {
      if (!prayers.contains(entry.key)) continue;
      final at = times
          .instant(entry.value)
          .subtract(Duration(minutes: minutesBefore));
      if (!at.isAfter(now.toUtc()) || at.isAfter(end)) continue;
      final index = prayerKeys.indexOf(entry.key);
      out.add(
        PlannedReminder(
          id: dayNumber * 10 + index,
          prayer: entry.key,
          at: at,
          minutesBefore: minutesBefore,
        ),
      );
    }
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return out;
}
