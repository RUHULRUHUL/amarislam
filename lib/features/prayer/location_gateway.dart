import 'package:amarislam/core/app_log.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

enum LocationStatus { ok, denied, deniedForever, serviceOff, failed }

typedef LocationResult = ({
  LocationStatus status,
  double? latitude,
  double? longitude,
});

/// The phone's location. Replaced by a fake in tests.
class LocationGateway {
  const LocationGateway();

  /// With [ask] false, never shows a permission dialog.
  Future<LocationResult> current({bool ask = true}) async {
    LocationResult fail(LocationStatus status) =>
        (status: status, latitude: null, longitude: null);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && ask) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return fail(LocationStatus.deniedForever);
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return fail(LocationStatus.denied);
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        return fail(LocationStatus.serviceOff);
      }
      // City-level accuracy is enough, and it answers quickly indoors.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return (
        status: LocationStatus.ok,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (e) {
      AppLog.error('location', e);
      return fail(LocationStatus.failed);
    }
  }

  /// The phone's IANA time zone, or null if it cannot be read.
  Future<String?> timeZone() async {
    try {
      return await const MethodChannel(
        'amarislam/device',
      ).invokeMethod<String>('timeZone');
    } catch (e) {
      AppLog.error('time_zone', e);
      return null;
    }
  }

  Future<void> openSettings(LocationStatus status) async {
    if (status == LocationStatus.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
