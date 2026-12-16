import 'dart:async';
import 'dart:math';

import 'package:adhan/adhan.dart';
import 'package:amarislam/features/prayer/location_gateway.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/features/qibla/compass_gateway.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

const _kaabaLatitude = 21.4225241;
const _kaabaLongitude = 39.8261818;

/// Degrees clockwise from true north.
double qiblaBearing(double latitude, double longitude) =>
    Qibla(Coordinates(latitude, longitude)).direction;

/// Signed turn from [heading] to [target], in (-180, 180].
double turnTowards(double heading, double target) {
  final turn = (target - heading) % 360;
  return turn > 180 ? turn - 360 : turn;
}

/// Low-pass filter that goes the short way round the circle.
double smoothHeading(double? previous, double next, [double weight = 0.2]) =>
    previous == null
    ? next % 360
    : (previous + turnTowards(previous, next) * weight) % 360;

class QiblaController extends GetxController {
  QiblaController({
    this.compass = const CompassGateway(),
    this.sensorTimeout = const Duration(seconds: 3),
  });

  final CompassGateway compass;
  final Duration sensorTimeout;

  final PrayerController prayer = Get.find<PrayerController>();

  /// Smoothed, from true north. Null until the sensor reports.
  final heading = Rxn<double>();
  final noSensor = false.obs;
  final inaccurate = false.obs;
  final isLoading = true.obs;

  static const alignedWithin = 4.0;

  /// Sensor error above this asks the user to calibrate.
  static const poorAccuracy = 30.0;

  StreamSubscription<Heading>? _subscription;
  Timer? _timeout;
  double _declination = 0;
  Worker? _placeWorker;

  PrayerPlace get _place => prayer.place.value.place;

  double get bearing => qiblaBearing(_place.latitude, _place.longitude);

  double get distanceKm =>
      Geolocator.distanceBetween(
        _place.latitude,
        _place.longitude,
        _kaabaLatitude,
        _kaabaLongitude,
      ) /
      1000;

  /// How far to turn; positive is clockwise.
  double? get turn =>
      heading.value == null ? null : turnTowards(heading.value!, bearing);

  bool get aligned => turn != null && turn!.abs() <= alignedWithin;

  /// Radians to draw the needle at, relative to the top of the phone.
  double get needleAngle => (bearing - (heading.value ?? 0)) * pi / 180;

  @override
  void onInit() {
    super.onInit();
    start();
  }

  Future<void> start() async {
    // In context: the user has just opened the Qibla screen.
    if (prayer.place.value.source == PlaceSource.fallback) {
      await prayer.useDeviceLocation();
    } else {
      await prayer.refreshIfAllowed();
    }
    if (isClosed) return;
    _placeWorker ??= ever(prayer.place, (_) => _updateDeclination());
    await _updateDeclination();
    if (isClosed) return;
    _listen();
    isLoading.value = false;
  }

  Future<void> _updateDeclination() async {
    _declination = await compass.declination(_place.latitude, _place.longitude);
  }

  void _listen() {
    _subscription?.cancel();
    final events = compass.headings;
    if (events == null) {
      noSensor.value = true;
      return;
    }
    noSensor.value = false;
    // Some phones expose a stream that never delivers.
    _timeout = Timer(sensorTimeout, () {
      if (heading.value == null) noSensor.value = true;
    });
    _subscription = events.listen((event) {
      final degrees = event.degrees;
      if (degrees == null) return;
      noSensor.value = false;
      final accuracy = event.accuracy;
      inaccurate.value =
          accuracy != null && (accuracy < 0 || accuracy > poorAccuracy);
      heading.value = smoothHeading(heading.value, degrees + _declination);
    });
  }

  @override
  void onClose() {
    _timeout?.cancel();
    _subscription?.cancel();
    _placeWorker?.dispose();
    super.onClose();
  }

  /// Whether the device location could not be used when asked.
  bool get locationProblem => prayer.locationStatus.value != LocationStatus.ok;
}
