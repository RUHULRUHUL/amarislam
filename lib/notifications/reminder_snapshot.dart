import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/notifications/notification_gateway.dart';
import 'package:amarislam/notifications/reminder_planner.dart';
import 'package:amarislam/core/app_log.dart';
import 'package:path_provider/path_provider.dart';

/// Everything needed to plan the reminders again without the app running: the
/// saved place and choices, plus the texts already in the user's language.
/// The background refill reads this file; it never opens the app's database,
/// which the app itself may be using.
class ReminderSnapshot {
  const ReminderSnapshot({
    required this.enabled,
    required this.exact,
    required this.latitude,
    required this.longitude,
    required this.timeZone,
    required this.method,
    required this.hanafiAsr,
    required this.adjustments,
    required this.prayers,
    required this.minutesBefore,
    required this.titles,
    required this.bodies,
    required this.channelName,
    required this.channelDescription,
  });

  final bool enabled;

  /// The user asked for exact timing (it still needs the system's approval).
  final bool exact;
  final double latitude;
  final double longitude;

  /// Null follows the phone's own time zone (device location).
  final String? timeZone;
  final String method;
  final bool hanafiAsr;
  final Map<String, int> adjustments;
  final Set<String> prayers;
  final int minutesBefore;
  final Map<String, String> titles;
  final Map<String, String> bodies;
  final String channelName;
  final String channelDescription;

  PrayerSchedule get schedule => PrayerSchedule(
    place: PrayerPlace(latitude, longitude, timeZone: timeZone),
    method: prayerMethods.firstWhere(
      (m) => m.name == method,
      orElse: () => CalculationMethod.karachi,
    ),
    hanafiAsr: hanafiAsr,
    adjustments: adjustments,
  );

  List<PlannedReminder> plan(DateTime now) => planPrayerReminders(
    schedule,
    now,
    prayers: prayers,
    minutesBefore: minutesBefore,
  );

  List<ScheduledReminder> reminders(DateTime now, String route) => [
    for (final r in plan(now))
      ScheduledReminder(
        r,
        titles[r.prayer] ?? r.prayer,
        bodies[r.prayer] ?? '',
        route,
      ),
  ];

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'exact': exact,
    'lat': latitude,
    'lon': longitude,
    'tz': timeZone,
    'method': method,
    'hanafi': hanafiAsr,
    'adjust': adjustments,
    'prayers': prayers.toList(),
    'before': minutesBefore,
    'titles': titles,
    'bodies': bodies,
    'channel': channelName,
    'channelDesc': channelDescription,
  };

  static ReminderSnapshot? fromJson(Object? raw) {
    if (raw is! Map) return null;
    try {
      return ReminderSnapshot(
        enabled: raw['enabled'] == true,
        exact: raw['exact'] == true,
        latitude: (raw['lat'] as num).toDouble(),
        longitude: (raw['lon'] as num).toDouble(),
        timeZone: raw['tz'] as String?,
        method: raw['method'] as String,
        hanafiAsr: raw['hanafi'] == true,
        adjustments: (raw['adjust'] as Map).cast<String, int>(),
        prayers: (raw['prayers'] as List).cast<String>().toSet(),
        minutesBefore: raw['before'] as int,
        titles: (raw['titles'] as Map).cast<String, String>(),
        bodies: (raw['bodies'] as Map).cast<String, String>(),
        channelName: raw['channel'] as String,
        channelDescription: raw['channelDesc'] as String,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Keeps the snapshot in the app's private storage.
class SnapshotStore {
  const SnapshotStore();

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/reminder_snapshot.json');
  }

  Future<void> save(ReminderSnapshot snapshot) async {
    try {
      final file = await _file();
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode(snapshot.toJson()), flush: true);
      await temp.rename(file.path);
    } catch (e) {
      AppLog.error('reminder_snapshot', e);
    }
  }

  Future<ReminderSnapshot?> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      return ReminderSnapshot.fromJson(jsonDecode(await file.readAsString()));
    } catch (e) {
      AppLog.error('reminder_snapshot', e);
      return null;
    }
  }
}
