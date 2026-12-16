import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:amarislam/features/calendar/hijri_date.dart';
import 'package:amarislam/features/calendar/islamic_events.dart';
import 'package:amarislam/features/prayer/city.dart';
import 'package:amarislam/features/prayer/location_gateway.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/features/prayer/regional_method.dart';
import 'package:amarislam/features/qibla/qibla_controller.dart';
import 'package:amarislam/features/ramadan/fasting_store.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'support/app_harness.dart';

final _cities = {
  for (final c in City.parse(File(City.asset).readAsStringSync())) c.id: c,
};

PrayerPlace _place(String id) {
  final c = _cities[id]!;
  return PrayerPlace(c.latitude, c.longitude, timeZone: c.timeZone);
}

var _box = 0;
Future<Box<dynamic>> _memoryBox() =>
    Hive.openBox('prayer${_box++}', bytes: Uint8List(0));

int _minutes(String hhmm) =>
    int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('times agree with an independent calculator within a few minutes', () {
    final fixture =
        jsonDecode(File('test/fixtures/prayer_times.json').readAsStringSync())
            as Map<String, dynamic>;
    const methods = {
      1: CalculationMethod.karachi,
      2: CalculationMethod.north_america,
      3: CalculationMethod.muslim_world_league,
      4: CalculationMethod.umm_al_qura,
    };
    final wrong = <String>[];
    for (final row in fixture['rows'] as List) {
      final day = DateTime.parse(row['date'] as String);
      final times = PrayerSchedule(
        place: _place(row['city'] as String),
        method: methods[row['method']]!,
        hanafiAsr: row['school'] == 1,
      ).forDay(day);
      final ours = {...times.prayers, 'sunrise': times.sunrise};
      (row['times'] as Map).forEach((key, value) {
        final t = ours[key]!;
        final difference = (t.hour * 60 + t.minute - _minutes(value as String))
            .abs();
        // Far from the equator the low sun makes libraries differ more.
        final allowed = _cities[row['city']]!.latitude.abs() > 45 ? 5 : 3;
        if (difference > allowed) {
          wrong.add('${row['city']} ${row['date']} $key: $difference min');
        }
      });
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('a chosen city follows its own daylight saving time', () {
    final london = _place('london');
    expect(london.offsetOn(DateTime(2026, 1, 15)), Duration.zero);
    expect(london.offsetOn(DateTime(2026, 6, 15)), const Duration(hours: 1));
  });

  test('places near the poles still get times, all year', () {
    for (final latitude in [69.65, 78.22, 90.0, -77.85]) {
      final schedule = PrayerSchedule(
        place: PrayerPlace(latitude, 18.96),
        utcOffset: const Duration(hours: 1),
      );
      expect(schedule.place.nearPole, isTrue);
      for (var day = 0; day < 365; day++) {
        schedule.forDay(DateTime(2026, 1, 1 + day));
      }
    }
  });

  test('next prayer counts down, and rolls over to tomorrow', () {
    final schedule = PrayerSchedule(place: _place('dhaka'));
    final morning = schedule.next(DateTime.utc(2026, 12, 11, 4, 30));
    expect(morning.key, 'dhuhr');
    expect(morning.remaining, greaterThan(Duration.zero));
    // 23:30 in Dhaka.
    final night = schedule.next(DateTime.utc(2026, 12, 11, 17, 30));
    expect(night.key, 'fajr');
    expect(night.time.day, 12);
  });

  test('adjustments and the Asr rule change the times', () {
    final day = DateTime(2026, 12, 11);
    final hanafi = PrayerSchedule(place: _place('dhaka')).forDay(day);
    final other = PrayerSchedule(
      place: _place('dhaka'),
      hanafiAsr: false,
      adjustments: const {'fajr': 5},
    ).forDay(day);
    expect(other.asr.isBefore(hanafi.asr), isTrue);
    expect(other.fajr.difference(hanafi.fajr), const Duration(minutes: 5));
  });

  test('Qibla bearing matches known values', () {
    for (final (city, bearing) in [
      ('dhaka', 277.6),
      ('london', 119.0),
      ('newyork', 58.5),
      ('jakarta', 295.2),
    ]) {
      final c = _cities[city]!;
      expect(qiblaBearing(c.latitude, c.longitude), closeTo(bearing, 1));
    }
  });

  test('turning and smoothing go the short way round', () {
    expect(turnTowards(350, 10), 20);
    expect(turnTowards(10, 350), -20);
    expect(smoothHeading(359, 3), closeTo(359.8, 0.001));
    expect(smoothHeading(null, -10), 350);
  });

  test('Hijri conversion at month boundaries, with the sighting offset', () {
    final ramadan = DateTime(2026, 2, 18);
    expect(HijriDate.of(ramadan), const HijriDate(1447, 9, 1));
    expect(HijriDate.of(DateTime(2026, 2, 17)).month, 8);
    // A local calendar one day behind.
    expect(HijriDate.of(ramadan, offset: -1).month, 8);
    for (var offset = -2; offset <= 2; offset++) {
      final first = const HijriDate(1447, 9, 1).toGregorian(offset: offset);
      expect(HijriDate.of(first, offset: offset), const HijriDate(1447, 9, 1));
    }
    expect(const HijriDate(1447, 12, 1).monthStart(1).year, 1448);
    expect(const HijriDate(1447, 1, 1).monthStart(-1).month, 12);
  });

  test('every event has both texts and a source', () {
    final events = IslamicEvent.parse(
      File(IslamicEvent.asset).readAsStringSync(),
    );
    for (final e in events) {
      for (final language in ['en', 'bn', 'ar']) {
        expect(e.title[language], isNotEmpty, reason: e.id);
        expect(e.text[language], isNotEmpty, reason: e.id);
      }
      expect(e.references, isNotEmpty, reason: e.id);
    }
    final eid = events.firstWhere((e) => e.id == 'eid_fitr');
    expect(eid.nextAfter(const HijriDate(1447, 10, 1)).year, 1447);
    expect(eid.nextAfter(const HijriDate(1447, 10, 2)).year, 1448);
  });

  test('each region starts with its usual method and Asr rule', () {
    for (final (zone, method, hanafi) in [
      (null, CalculationMethod.karachi, true),
      ('Asia/Dhaka', CalculationMethod.karachi, true),
      ('Asia/Riyadh', CalculationMethod.umm_al_qura, false),
      ('America/Indiana/Indianapolis', CalculationMethod.north_america, false),
      ('Europe/London', CalculationMethod.muslim_world_league, false),
      ('Asia/Jakarta', CalculationMethod.singapore, false),
    ]) {
      expect(conventionFor(zone), (method: method, hanafiAsr: hanafi));
    }
  });

  test('the method follows the place until the user chooses one', () async {
    final prefs = Preferences(await _memoryBox());
    PrayerController make() => PrayerController(
      prefs,
      gateway: FakeLocation(LocationStatus.ok, 'Asia/Dubai'),
    )..onInit();
    final prayer = make();
    // Dhaka until a place is given, whatever the phone's zone.
    expect(prayer.method, CalculationMethod.karachi);
    await prayer.useDeviceLocation();
    await pumpEventQueue();
    expect(prayer.method, CalculationMethod.dubai);
    await prayer.chooseCity(_cities['makkah']!);
    expect(prayer.method, CalculationMethod.umm_al_qura);

    await prayer.setMethod(CalculationMethod.egyptian);
    await prayer.chooseCity(_cities['london']!);
    expect(make().method, CalculationMethod.egyptian);
    await prayer.followRegion();
    expect(prayer.method, CalculationMethod.muslim_world_league);
    expect(prayer.hanafiAsr, isFalse);
    prayer.onClose();
  });

  test('every Bangladesh district is listed once, with all names', () {
    final districts = _cities.values.where((c) => c.timeZone == 'Asia/Dhaka');
    expect(districts, hasLength(64));
    expect({for (final c in districts) c.name['bn']}, hasLength(64));
    for (final c in _cities.values) {
      for (final language in ['en', 'bn', 'ar']) {
        expect(c.name[language], isNotEmpty, reason: c.id);
      }
    }
  });

  test('minute corrections belong to the city they were set in', () async {
    final prefs = Preferences(await _memoryBox());
    PrayerController make() => PrayerController(prefs, gateway: FakeLocation());
    final prayer = make();
    await prayer.loadCities();
    await prayer.chooseCity(_cities['dinajpur']!);
    await prayer.setAdjustment('maghrib', 3);
    await prayer.chooseCity(_cities['dhaka']!);
    expect(prayer.adjustments, isEmpty);
    await prayer.setAdjustment('fajr', -2);
    await prayer.chooseCity(_cities['dinajpur']!);
    expect(prayer.adjustments, {'maghrib': 3});

    final reopened = make();
    await reopened.loadCities();
    expect(reopened.adjustments, {'maghrib': 3});
  });

  test('the device location takes the nearest city, if one is near', () async {
    final prayer = PrayerController(
      Preferences(await _memoryBox()),
      gateway: FakeLocation(),
    );
    await prayer.loadCities();
    // The fake device is in north Dhaka.
    await prayer.useDeviceLocation();
    expect(prayer.adjustmentCity!.id, 'dhaka');
    prayer.place.value = const SavedPlace(
      PlaceSource.device,
      PrayerPlace(0, 0),
    );
    expect(prayer.adjustmentCity, isNull);
  });

  group('location', () {
    PrayerController controller(Preferences prefs, LocationStatus status) =>
        PrayerController(prefs, gateway: FakeLocation(status));

    test('granted: the device location is used and remembered', () async {
      final prefs = Preferences(await _memoryBox());
      final prayer = controller(prefs, LocationStatus.ok);
      expect(prayer.place.value.source, PlaceSource.fallback);
      await prayer.useDeviceLocation();
      expect(prayer.place.value.source, PlaceSource.device);
      expect(
        controller(prefs, LocationStatus.ok).place.value.source,
        PlaceSource.device,
      );
    });

    for (final status in [
      LocationStatus.denied,
      LocationStatus.deniedForever,
      LocationStatus.serviceOff,
      LocationStatus.failed,
    ]) {
      test('${status.name}: the old place stays, a city still works', () async {
        final prayer = controller(Preferences(await _memoryBox()), status);
        expect(await prayer.useDeviceLocation(), status);
        expect(prayer.place.value.source, PlaceSource.fallback);
        await prayer.chooseCity(_cities['sylhet']!);
        expect(prayer.place.value.source, PlaceSource.city);
        expect(prayer.locationStatus.value, LocationStatus.ok);
      });
    }

    test('a damaged saved place falls back to Dhaka', () {
      expect(SavedPlace.fromMap({'source': 'mars'}), SavedPlace.dhaka);
    });
  });

  test('fasts, notes and checklist are kept per day', () async {
    final store = FastingStore(await _memoryBox());
    final day = DateTime(2026, 2, 18);
    await store.save(day, FastStatus.missed, 'ill');
    await store.save(DateTime(2026, 3, 30), FastStatus.fasted, '');
    expect(store.records.map((r) => r.status), [
      FastStatus.fasted,
      FastStatus.missed,
    ]);
    expect(store.record(day).note, 'ill');
    await store.save(day, FastStatus.none, '');
    expect(store.records, hasLength(1));
    await store.toggle(day, 'check_dua');
    expect(store.done(day), {'check_dua'});
    await store.toggle(day, 'check_dua');
    expect(store.done(day), isEmpty);
  });
}
