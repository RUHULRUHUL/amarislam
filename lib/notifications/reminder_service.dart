import 'dart:async';

import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/notifications/notification_gateway.dart';
import 'package:amarislam/notifications/reminder_refill.dart';
import 'package:amarislam/notifications/reminder_snapshot.dart';
import 'package:amarislam/notifications/reminder_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Keeps the next two weeks of prayer reminders scheduled. It plans again when
/// the place, method, corrections, language or choices change, and whenever
/// the app opens, so the window never runs dry while the app is in use.
class ReminderService extends GetxService with WidgetsBindingObserver {
  ReminderService({
    required this.gateway,
    required this.settings,
    required this.prayer,
    this.refill = const NoRefill(),
    this.store = const SnapshotStore(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Notification taps may only open these screens; anything else is ignored.
  static const allowedRoutes = {Routes.prayer};

  final NotificationGateway gateway;
  final ReminderSettings settings;
  final PrayerController prayer;
  final BackgroundRefill refill;
  final SnapshotStore store;
  final DateTime Function() _clock;

  /// A route from a tap that started the app, opened once the app is up.
  String? pendingRoute;
  bool _shellReady = false;

  Future<void> _queue = Future.value();
  final _subscriptions = <Worker>[];
  bool _started = false;

  /// Whether the system lets this app show notifications.
  final allowed = false.obs;

  /// Whether the system currently lets this app set exact alarms.
  final exactGranted = false.obs;

  /// Call once the translations are ready.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await gateway.init(
        onTap: openRoute,
        channelName: 'reminder_channel'.tr,
        channelDescription: 'reminder_channel_desc'.tr,
      );
      final launch = await gateway.launchPayload();
      if (launch != null && allowedRoutes.contains(launch)) {
        if (_shellReady) {
          openRoute(launch);
        } else {
          pendingRoute = launch;
        }
      }
    } catch (e) {
      AppLog.error('reminder', e);
    }
    WidgetsBinding.instance.addObserver(this);
    for (final rx in <RxInterface<Object?>>[
      prayer.place,
      prayer.methodChoice,
      prayer.asrChoice,
      prayer.cityAdjustments,
      settings.enabled,
      settings.prayers,
      settings.minutesBefore,
      settings.exact,
      Get.find<LocaleController>().language,
    ]) {
      _subscriptions.add(ever(rx, (_) => sync()));
    }
    await sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) sync();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final w in _subscriptions) {
      w.dispose();
    }
    super.onClose();
  }

  /// Opens [route] if it is on the allow-list; otherwise does nothing, which
  /// leaves the user on Home.
  void openRoute(String route) {
    if (allowedRoutes.contains(route)) Get.toNamed(route);
  }

  /// Takes the route saved from a launching tap. Call once, from the shell.
  String? takePendingRoute() {
    _shellReady = true;
    final route = pendingRoute;
    pendingRoute = null;
    return route;
  }

  /// Turns reminders on after asking for permission. False when refused, in
  /// which case they stay off.
  Future<bool> enable() async {
    var ok = await gateway.permitted();
    if (!ok) ok = await gateway.requestPermission();
    allowed.value = ok;
    if (!ok) return false;
    await settings.setEnabled(true);
    return true;
  }

  Future<void> disable() => settings.setEnabled(false);

  /// Turns exact timing on. If the system has not allowed it yet, opens the
  /// system screen; the choice takes effect when the user comes back.
  Future<void> setExact(bool on) async {
    await settings.setExact(on);
    if (on && !await gateway.canScheduleExact()) await gateway.requestExact();
  }

  /// Plans and schedules again. Calls run one after another, so quick changes
  /// cannot leave a mix of old and new reminders.
  Future<void> sync() {
    _queue = _queue.then((_) => _sync()).catchError((Object e) {
      AppLog.error('reminder', e);
    });
    return _queue;
  }

  Future<void> _sync() async {
    final permitted = await gateway.permitted();
    allowed.value = permitted;
    final canExact = await gateway.canScheduleExact();
    exactGranted.value = canExact;
    final on = settings.enabled.value && permitted;
    final snapshot = _snapshot(on);
    // Kept for the background refill, which cannot reach the app's state.
    await store.save(snapshot);
    if (!on) {
      // Turned off in the app or in system settings: leave nothing behind.
      await gateway.cancelAll();
      await refill.stop();
      return;
    }
    await gateway.replaceAll(
      snapshot.reminders(_clock(), Routes.prayer),
      exact: settings.exact.value && canExact,
    );
    await refill.start();
  }

  ReminderSnapshot _snapshot(bool enabled) {
    final saved = prayer.place.value.place;
    final minutes = settings.minutesBefore.value;
    final l10n = Get.find<LocaleController>();
    return ReminderSnapshot(
      enabled: enabled,
      exact: settings.exact.value,
      latitude: saved.latitude,
      longitude: saved.longitude,
      timeZone: saved.timeZone,
      method: prayer.method.name,
      hanafiAsr: prayer.hanafiAsr,
      adjustments: Map.of(prayer.adjustments),
      prayers: settings.prayers.toSet(),
      minutesBefore: minutes,
      titles: {for (final k in prayerKeys) k: k.tr},
      bodies: {
        for (final k in prayerKeys)
          k: minutes == 0
              ? 'reminder_now'.trParams({'prayer': k.tr})
              : 'reminder_before'.trParams({
                  'prayer': k.tr,
                  'minutes': l10n.number(minutes),
                }),
      },
      channelName: 'reminder_channel'.tr,
      channelDescription: 'reminder_channel_desc'.tr,
    );
  }
}
