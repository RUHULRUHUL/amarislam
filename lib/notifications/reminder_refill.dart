import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/notifications/notification_gateway.dart';
import 'package:amarislam/notifications/reminder_snapshot.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

const _taskName = 'prayerReminderRefill';
const _uniqueName = 'prayerReminderRefill.periodic';

/// Plans the reminders again from the saved snapshot. Used by the background
/// refill, so it must work without the app, GetX or the database.
Future<void> refillReminders({
  NotificationGateway? gateway,
  SnapshotStore store = const SnapshotStore(),
  DateTime Function()? clock,
}) async {
  final snapshot = await store.load();
  final target = gateway ?? LocalNotificationGateway();
  if (snapshot == null) return;
  await target.init(
    onTap: (_) {},
    channelName: snapshot.channelName,
    channelDescription: snapshot.channelDescription,
  );
  if (!snapshot.enabled || !await target.permitted()) {
    await target.cancelAll();
    return;
  }
  final exact = snapshot.exact && await target.canScheduleExact();
  await target.replaceAll(
    snapshot.reminders((clock ?? DateTime.now)(), Routes.prayer),
    exact: exact,
  );
}

/// Runs in the background isolate.
@pragma('vm:entry-point')
void reminderRefillDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await refillReminders();
      return true;
    } catch (e) {
      AppLog.error('reminder_refill', e);
      return false;
    }
  });
}

/// Starts and stops the light periodic refill. It re-schedules the next two
/// weeks, which repairs reminders after a time-zone or clock change and keeps
/// the window full when the app is not opened. It does no network or location
/// work.
abstract class BackgroundRefill {
  const BackgroundRefill();
  Future<void> start();
  Future<void> stop();
}

class WorkmanagerRefill extends BackgroundRefill {
  const WorkmanagerRefill();

  @override
  Future<void> start() async {
    try {
      await Workmanager().initialize(reminderRefillDispatcher);
      await Workmanager().registerPeriodicTask(
        _uniqueName,
        _taskName,
        frequency: const Duration(hours: 8),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(requiresBatteryNotLow: true),
      );
    } catch (e) {
      AppLog.error('reminder_refill', e);
    }
  }

  @override
  Future<void> stop() async {
    try {
      await Workmanager().cancelByUniqueName(_uniqueName);
    } catch (e) {
      AppLog.error('reminder_refill', e);
    }
  }
}

class NoRefill extends BackgroundRefill {
  const NoRefill();
  @override
  Future<void> start() async {}
  @override
  Future<void> stop() async {}
}
