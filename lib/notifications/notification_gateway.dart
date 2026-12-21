import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/notifications/reminder_planner.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// A notification ready to show: its text is already in the user's language.
class ScheduledReminder {
  const ScheduledReminder(this.reminder, this.title, this.body, this.payload);

  final PlannedReminder reminder;
  final String title;
  final String body;

  /// The route to open on tap. Checked against an allow-list when used.
  final String payload;
}

/// What the app needs from the phone's notification system. Replaced in tests.
abstract class NotificationGateway {
  const NotificationGateway();

  /// Prepares channels and the tap handler. [onTap] gets the payload.
  Future<void> init({
    required void Function(String payload) onTap,
    required String channelName,
    required String channelDescription,
  });

  /// The payload of the notification that opened the app, if one did.
  Future<String?> launchPayload();

  /// Whether the user allows this app to show notifications.
  Future<bool> permitted();

  /// Asks the user (Android 13 and later). True when allowed.
  Future<bool> requestPermission();

  /// Makes the scheduled prayer reminders exactly [items]: any other prayer
  /// reminder is removed. Safe to call again with the same list.
  ///
  /// With [exact] true, uses exact alarms; if the system refuses one, that
  /// reminder falls back to inexact.
  Future<void> replaceAll(List<ScheduledReminder> items, {bool exact = false});

  Future<void> cancelAll();

  /// Whether the system lets this app set exact alarms right now.
  Future<bool> canScheduleExact();

  /// Opens the system screen where the user may allow exact alarms.
  Future<void> requestExact();
}

/// Uses `flutter_local_notifications`. Reminders are inexact on purpose: the
/// system may delay one by a few minutes to save battery, and no special
/// permission is needed (decision D8).
class LocalNotificationGateway extends NotificationGateway {
  LocalNotificationGateway();

  static const channelId = 'prayer_reminders';

  final _plugin = FlutterLocalNotificationsPlugin();
  late AndroidNotificationDetails _details;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> init({
    required void Function(String payload) onTap,
    required String channelName,
    required String channelDescription,
  }) async {
    _details = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onTap(payload);
      },
    );
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.high,
      ),
    );
  }

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    return details?.notificationResponse?.payload;
  }

  @override
  Future<bool> permitted() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<bool> canScheduleExact() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  @override
  Future<void> requestExact() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> replaceAll(
    List<ScheduledReminder> items, {
    bool exact = false,
  }) async {
    final wanted = {for (final i in items) i.reminder.id};
    // Only prayer reminders: other categories use other id ranges.
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (pending.id < prayerIdLimit && !wanted.contains(pending.id)) {
        await _plugin.cancel(id: pending.id);
      }
    }
    var useExact = exact;
    for (final item in items) {
      try {
        try {
          await _schedule(item, useExact);
        } on PlatformException catch (e) {
          if (!useExact || e.code != 'exact_alarms_not_permitted') rethrow;
          // Permission was withdrawn: use inexact for the rest.
          useExact = false;
          await _schedule(item, false);
        }
      } catch (e) {
        // One failure must not stop the others.
        AppLog.error('reminder', e);
      }
    }
  }

  Future<void> _schedule(ScheduledReminder item, bool exact) =>
      _plugin.zonedSchedule(
        id: item.reminder.id,
        title: item.title,
        body: item.body,
        scheduledDate: tz.TZDateTime.from(item.reminder.at, tz.UTC),
        notificationDetails: NotificationDetails(android: _details),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: item.payload,
      );

  @override
  Future<void> cancelAll() async {
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (pending.id < prayerIdLimit) await _plugin.cancel(id: pending.id);
    }
  }
}

/// Used when the notification system could not start: nothing is shown and
/// the app carries on.
class NoNotifications extends NotificationGateway {
  const NoNotifications();

  @override
  Future<void> init({
    required void Function(String payload) onTap,
    required String channelName,
    required String channelDescription,
  }) async {}

  @override
  Future<String?> launchPayload() async => null;

  @override
  Future<bool> permitted() async => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> replaceAll(
    List<ScheduledReminder> items, {
    bool exact = false,
  }) async {}

  @override
  Future<bool> canScheduleExact() async => false;

  @override
  Future<void> requestExact() async {}

  @override
  Future<void> cancelAll() async {}
}
