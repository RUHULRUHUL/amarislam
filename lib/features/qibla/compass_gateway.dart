import 'package:amarislam/core/app_log.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';

/// A compass reading: degrees clockwise from magnetic north, and the sensor's
/// own error estimate in degrees (negative or null when unknown).
typedef Heading = ({double? degrees, double? accuracy});

/// The phone's compass. Replaced by a fake in tests.
class CompassGateway {
  const CompassGateway();

  static const _channel = MethodChannel('amarislam/compass');

  /// Null when the phone has no compass.
  Stream<Heading>? get headings => FlutterCompass.events?.map(
    (e) => (degrees: e.heading, accuracy: e.accuracy),
  );

  /// Degrees to add to a magnetic heading to get a true one.
  Future<double> declination(double latitude, double longitude) async {
    try {
      return await _channel.invokeMethod<double>('declination', {
            'latitude': latitude,
            'longitude': longitude,
          }) ??
          0;
    } catch (e) {
      // Only Android answers; elsewhere the magnetic heading is used.
      AppLog.error('declination', e);
      return 0;
    }
  }
}
