import 'package:adhan/adhan.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Calculation methods offered to the user, by the library's names.
const prayerMethods = [
  CalculationMethod.karachi,
  CalculationMethod.muslim_world_league,
  CalculationMethod.umm_al_qura,
  CalculationMethod.egyptian,
  CalculationMethod.dubai,
  CalculationMethod.qatar,
  CalculationMethod.kuwait,
  CalculationMethod.singapore,
  CalculationMethod.turkey,
  CalculationMethod.north_america,
  CalculationMethod.moon_sighting_committee,
  CalculationMethod.tehran,
];

/// The five prayers, in order. Also their translation keys.
const prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// Where times are calculated for.
class PrayerPlace {
  const PrayerPlace(this.latitude, this.longitude, {this.timeZone});

  final double latitude;
  final double longitude;

  /// Beyond this the sun does not rise and set every day.
  static const maxLatitude = 65.0;

  /// Whether times come from the nearest latitude that has them.
  bool get nearPole => latitude.abs() > maxLatitude;

  double get calculationLatitude =>
      latitude.clamp(-maxLatitude, maxLatitude).toDouble();

  /// IANA name for a chosen city. Null means the phone's own time zone.
  final String? timeZone;

  static bool _zonesLoaded = false;

  /// Offset from UTC at noon of [day].
  Duration offsetOn(DateTime day) {
    final noon = DateTime(day.year, day.month, day.day, 12);
    final zone = timeZone;
    if (zone == null) return noon.timeZoneOffset;
    if (!_zonesLoaded) {
      tz_data.initializeTimeZones();
      _zonesLoaded = true;
    }
    return tz.TZDateTime(
      tz.getLocation(zone),
      day.year,
      day.month,
      day.day,
      12,
    ).timeZoneOffset;
  }
}

/// The times of one day, as clock readings at the place they are for. They are
/// held in UTC `DateTime`s so that the phone's zone never shifts them.
class DayTimes {
  const DayTimes({
    required this.date,
    required this.utcOffset,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime date;
  final Duration utcOffset;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  /// The five prayers, keyed as [prayerKeys].
  Map<String, DateTime> get prayers => {
    'fajr': fajr,
    'dhuhr': dhuhr,
    'asr': asr,
    'maghrib': maghrib,
    'isha': isha,
  };

  /// The real moment of one of these clock readings.
  DateTime instant(DateTime wallTime) => wallTime.subtract(utcOffset);
}

class NextPrayer {
  const NextPrayer(this.key, this.time, this.remaining);

  final String key;

  /// Clock reading at the place.
  final DateTime time;
  final Duration remaining;
}

/// Calculates prayer times for one place with one set of settings. Reminder
/// scheduling (Phase 10) reads from here.
class PrayerSchedule {
  const PrayerSchedule({
    required this.place,
    this.method = CalculationMethod.karachi,
    this.hanafiAsr = true,
    this.adjustments = const {},
    this.utcOffset,
  });

  final PrayerPlace place;
  final CalculationMethod method;
  final bool hanafiAsr;

  /// Minutes the user adds to each prayer, keyed as [prayerKeys].
  final Map<String, int> adjustments;

  /// For tests; otherwise the offset follows [place].
  final Duration? utcOffset;

  DayTimes forDay(DateTime day) {
    final offset = utcOffset ?? place.offsetOn(day);
    final params = method.getParameters()
      ..madhab = hanafiAsr ? Madhab.hanafi : Madhab.shafi;
    // Where the sun never gets low enough (summer, far north or south),
    // Fajr and Isha take a share of the night by the method's angle. Methods
    // that place Isha a fixed time after Maghrib keep the library's rule.
    if (params.ishaAngle != null && params.ishaInterval == 0) {
      params.highLatitudeRule = HighLatitudeRule.twilight_angle;
    }
    final times = PrayerTimes(
      Coordinates(place.calculationLatitude, place.longitude),
      DateComponents(day.year, day.month, day.day),
      params,
      utcOffset: offset,
    );
    DateTime add(DateTime t, String key) =>
        t.add(Duration(minutes: adjustments[key] ?? 0));
    return DayTimes(
      date: DateTime(day.year, day.month, day.day),
      utcOffset: offset,
      fajr: add(times.fajr, 'fajr'),
      sunrise: times.sunrise,
      dhuhr: add(times.dhuhr, 'dhuhr'),
      asr: add(times.asr, 'asr'),
      maghrib: add(times.maghrib, 'maghrib'),
      isha: add(times.isha, 'isha'),
    );
  }

  /// The clock at the place at the real moment [now].
  DateTime wallClock(DateTime now) {
    final utc = now.toUtc();
    return utc.add(utcOffset ?? place.offsetOn(utc));
  }

  /// The first prayer after [now]; tomorrow's Fajr once Isha has passed.
  NextPrayer next(DateTime now) {
    final here = wallClock(now);
    for (var day = -1; day <= 2; day++) {
      final times = forDay(DateTime(here.year, here.month, here.day + day));
      for (final entry in times.prayers.entries) {
        final left = times.instant(entry.value).difference(now.toUtc());
        if (left > Duration.zero) {
          return NextPrayer(entry.key, entry.value, left);
        }
      }
    }
    throw StateError('no prayer within two days');
  }
}
