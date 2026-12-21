import 'dart:typed_data';

import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/notifications/notification_gateway.dart';
import 'package:amarislam/notifications/reminder_planner.dart';
import 'package:amarislam/notifications/reminder_refill.dart';
import 'package:amarislam/notifications/reminder_service.dart';
import 'package:amarislam/notifications/reminder_snapshot.dart';
import 'package:amarislam/features/prayer/city.dart';
import 'package:amarislam/notifications/reminder_settings.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import 'support/app_harness.dart';

class FakeNotifications extends NotificationGateway {
  FakeNotifications({this.allowed = true});

  bool allowed;
  bool asked = false;
  String? launch;
  void Function(String)? onTap;
  List<ScheduledReminder> scheduled = [];
  int replaced = 0;

  @override
  Future<void> init({
    required void Function(String payload) onTap,
    required String channelName,
    required String channelDescription,
  }) async => this.onTap = onTap;

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> permitted() async => allowed;

  @override
  Future<bool> requestPermission() async {
    asked = true;
    return allowed;
  }

  bool exactAllowed = false;
  bool? lastExact;
  bool exactAsked = false;

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<void> requestExact() async => exactAsked = true;

  @override
  Future<void> replaceAll(
    List<ScheduledReminder> items, {
    bool exact = false,
  }) async {
    replaced++;
    lastExact = exact;
    scheduled = items;
  }

  @override
  Future<void> cancelAll() async => scheduled = [];
}

class MemorySnapshots extends SnapshotStore {
  MemorySnapshots();
  ReminderSnapshot? held;
  @override
  Future<void> save(ReminderSnapshot snapshot) async => held = snapshot;
  @override
  Future<ReminderSnapshot?> load() async => held;
}

const _dhaka = PrayerPlace(23.8103, 90.4125, timeZone: 'Asia/Dhaka');
final _now = DateTime.utc(2026, 12, 21, 4); // 10:00 in Dhaka

void main() {
  useAppStorage();

  group('planner', () {
    const schedule = PrayerSchedule(place: _dhaka);
    final all = {...prayerKeys};

    test('covers the window, in order, with no past times', () {
      final plan = planPrayerReminders(schedule, _now, prayers: all);
      expect(plan.first.at.isAfter(_now), isTrue);
      expect(plan.length, inInclusiveRange(14 * 5 - 5, 14 * 5 + 5));
      expect(plan.last.at.isBefore(_now.add(const Duration(days: 14))), isTrue);
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].at.isAfter(plan[i - 1].at), isTrue);
      }
      // 10:00 in Dhaka: Fajr has passed, Dhuhr is next.
      expect(plan.first.prayer, 'dhuhr');
    });

    test('ids are unique, small and the same every time', () {
      final a = planPrayerReminders(schedule, _now, prayers: all);
      final b = planPrayerReminders(schedule, _now, prayers: all);
      expect(a, b);
      expect({for (final r in a) r.id}, hasLength(a.length));
      expect(a.every((r) => r.id > 0 && r.id < prayerIdLimit), isTrue);
      // An hour later, the same prayer keeps its id.
      final later = planPrayerReminders(
        schedule,
        _now.add(const Duration(hours: 1)),
        prayers: all,
      );
      expect(later.first.id, a.first.id);
    });

    test('only chosen prayers, shifted by the offset', () {
      final base = planPrayerReminders(schedule, _now, prayers: {'maghrib'});
      final early = planPrayerReminders(
        schedule,
        _now,
        prayers: {'maghrib'},
        minutesBefore: 15,
      );
      expect(base.every((r) => r.prayer == 'maghrib'), isTrue);
      expect(
        base.first.at.difference(early.first.at),
        const Duration(minutes: 15),
      );
      expect(planPrayerReminders(schedule, _now, prayers: const {}), isEmpty);
    });

    test('follows the clock change of the chosen place', () {
      const newYork = PrayerSchedule(
        place: PrayerPlace(40.7128, -74.006, timeZone: 'America/New_York'),
      );
      // The clocks go back on 2026-11-01. Dhuhr follows the sun, so its real
      // moment barely moves; the plan must have one per day, no gap or repeat.
      final plan = planPrayerReminders(
        newYork,
        DateTime.utc(2026, 10, 28, 12),
        prayers: {'dhuhr'},
      );
      final days = [
        for (final r in plan) DateTime.utc(r.at.year, r.at.month, r.at.day),
      ];
      expect(days.toSet(), hasLength(days.length));
      expect(days.length, inInclusiveRange(13, 15));
      final hours = [for (final r in plan) r.at.hour + r.at.minute / 60];
      expect(
        hours.reduce((a, b) => a > b ? a : b) -
            hours.reduce((a, b) => a < b ? a : b),
        lessThan(0.5),
      );
    });
  });

  group('service', () {
    late FakeNotifications fake;
    late ReminderSettings settings;
    late PrayerController prayer;
    late ReminderService service;

    Future<void> build({bool allowed = true, bool enabled = true}) async {
      Get.reset();
      final prefs = Preferences(
        await Hive.openBox(
          'rp${DateTime.now().microsecondsSinceEpoch}',
          bytes: Uint8List(0),
        ),
      );
      await prefs.setPrayerPlace(
        const SavedPlace(PlaceSource.city, _dhaka, {'en': 'Dhaka'}).toMap(),
      );
      Get.put(LocaleController(prefs));
      prayer = PrayerController(prefs, clock: () => _now);
      settings = ReminderSettings(prefs.box);
      if (enabled) await settings.setEnabled(true);
      fake = FakeNotifications(allowed: allowed);
      service = ReminderService(
        gateway: fake,
        settings: settings,
        prayer: prayer,
        clock: () => _now,
      );
    }

    test('repeated syncs leave one reminder per prayer and day', () async {
      await build();
      await service.start();
      await service.sync();
      await service.sync();
      final ids = fake.scheduled.map((s) => s.reminder.id).toList();
      expect(ids, isNotEmpty);
      expect(ids.toSet(), hasLength(ids.length));
      expect(fake.scheduled.first.payload, '/prayer');
    });

    test('permission denied keeps everything off and safe', () async {
      await build(allowed: false, enabled: false);
      await service.start();
      expect(await service.enable(), isFalse);
      expect(fake.asked, isTrue);
      expect(settings.enabled.value, isFalse);
      expect(fake.scheduled, isEmpty);
    });

    test('allowing turns reminders on', () async {
      await build(enabled: false);
      await service.start();
      expect(fake.scheduled, isEmpty);
      expect(await service.enable(), isTrue);
      await service.sync();
      expect(fake.scheduled, isNotEmpty);
    });

    test('turning off, or revoking in system settings, removes all', () async {
      await build();
      await service.start();
      expect(fake.scheduled, isNotEmpty);
      fake.allowed = false;
      await service.sync();
      expect(fake.scheduled, isEmpty);
      fake.allowed = true;
      await service.sync();
      expect(fake.scheduled, isNotEmpty);
      await service.disable();
      await service.sync();
      expect(fake.scheduled, isEmpty);
    });

    test('a changed choice or place plans again', () async {
      await build();
      await service.start();
      await settings.setPrayer('fajr', false);
      await service.sync();
      expect(fake.scheduled.any((s) => s.reminder.prayer == 'fajr'), isFalse);
      final first = fake.scheduled.first.reminder.at;
      await settings.setMinutesBefore(10);
      await service.sync();
      expect(
        first.difference(fake.scheduled.first.reminder.at),
        const Duration(minutes: 10),
      );
    });

    test('exact timing is used only when asked for and allowed', () async {
      await build();
      await service.start();
      expect(fake.lastExact, isFalse);
      await settings.setExact(true);
      await service.sync();
      expect(fake.lastExact, isFalse, reason: 'system has not allowed it');
      fake.exactAllowed = true;
      await service.sync();
      expect(fake.lastExact, isTrue);
      expect(service.exactGranted.value, isTrue);
      fake.exactAllowed = false; // withdrawn in system settings
      await service.sync();
      expect(fake.lastExact, isFalse);
      expect(fake.scheduled, isNotEmpty, reason: 'falls back, not dropped');
    });

    test('asking for exact opens the system screen when not allowed', () async {
      await build();
      await service.start();
      await service.setExact(true);
      expect(fake.exactAsked, isTrue);
    });

    test('moving to another city plans that city without leftovers', () async {
      await build();
      await service.start();
      final before = fake.scheduled.first.reminder.at;
      await prayer.chooseCity(
        City.fromJson({
          'id': 'london',
          'name': {'en': 'London'},
          'lat': 51.5,
          'lng': -0.12,
          'tz': 'Europe/London',
        }),
      );
      await service.sync();
      expect(fake.scheduled.first.reminder.at, isNot(before));
      final ids = fake.scheduled.map((s) => s.reminder.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('changing a prayer correction moves that prayer', () async {
      await build();
      await service.start();
      final dhuhr = fake.scheduled.firstWhere(
        (s) => s.reminder.prayer == 'dhuhr',
      );
      prayer.cityAdjustments[prayer.adjustmentCity?.id ?? 'elsewhere'] = {
        'dhuhr': 7,
      };
      prayer.cityAdjustments.refresh();
      await service.sync();
      final moved = fake.scheduled.firstWhere(
        (s) => s.reminder.id == dhuhr.reminder.id,
      );
      expect(
        moved.reminder.at.difference(dhuhr.reminder.at),
        const Duration(minutes: 7),
      );
    });

    test(
      'the saved snapshot refills the same reminders without the app',
      () async {
        await build();
        final store = MemorySnapshots();
        service = ReminderService(
          gateway: fake,
          settings: settings,
          prayer: prayer,
          store: store,
          clock: () => _now,
        );
        await service.start();
        final planned = fake.scheduled.map((s) => s.reminder).toList();
        final other = FakeNotifications();
        await refillReminders(gateway: other, store: store, clock: () => _now);
        expect(other.scheduled.map((s) => s.reminder).toList(), planned);
        expect(other.scheduled.first.title, isNotEmpty);
        // Off in the app: the refill leaves nothing behind.
        await settings.setEnabled(false);
        await service.sync();
        await refillReminders(gateway: other, store: store, clock: () => _now);
        expect(other.scheduled, isEmpty);
      },
    );

    test('taps open only allowed screens', () async {
      await build();
      fake.launch = '/prayer';
      await service.start();
      expect(service.takePendingRoute(), '/prayer');
      expect(service.takePendingRoute(), isNull);

      await build();
      fake.launch = '/settingScreen';
      await service.start();
      expect(service.takePendingRoute(), isNull);
    });
  });
}
