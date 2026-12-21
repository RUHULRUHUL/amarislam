import 'package:adhan/adhan.dart';
import 'package:amarislam/features/prayer/city.dart';
import 'package:amarislam/features/prayer/location_gateway.dart';
import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:amarislam/features/prayer/regional_method.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

/// Which location the times are for.
enum PlaceSource { fallback, device, city }

class SavedPlace {
  const SavedPlace(this.source, this.place, [this.cityName = const {}]);

  /// Used until the user shares a location or picks a city.
  static const dhaka = SavedPlace(
    PlaceSource.fallback,
    PrayerPlace(23.8103, 90.4125, timeZone: 'Asia/Dhaka'),
    {'en': 'Dhaka', 'bn': 'ঢাকা', 'ar': 'دكا'},
  );

  final PlaceSource source;
  final PrayerPlace place;

  /// Empty for the device location.
  final Map<String, String> cityName;

  static SavedPlace fromMap(Map<String, dynamic>? map) {
    if (map == null) return dhaka;
    final source = PlaceSource.values.firstWhereOrNull(
      (s) => s.name == map['source'],
    );
    final lat = map['lat'];
    final lng = map['lng'];
    if (source == null || lat is! num || lng is! num) return dhaka;
    return SavedPlace(
      source,
      PrayerPlace(
        lat.toDouble(),
        lng.toDouble(),
        timeZone: map['tz'] as String?,
      ),
      (map['name'] as Map?)?.cast<String, String>() ?? const {},
    );
  }

  Map<String, dynamic> toMap() => {
    'source': source.name,
    'lat': place.latitude,
    'lng': place.longitude,
    'tz': place.timeZone,
    'name': cityName,
  };
}

/// The one place location and calculation settings live. Screens rebuild from
/// [schedule], so a change recalculates everything.
class PrayerController extends GetxController with WidgetsBindingObserver {
  PrayerController(
    this._prefs, {
    this.gateway = const LocationGateway(),
    DateTime Function()? clock,
    this.utcOffset,
  }) : clock = clock ?? DateTime.now;

  final Preferences _prefs;
  final LocationGateway gateway;
  final DateTime Function() clock;

  /// For tests.
  final Duration? utcOffset;

  late final place = SavedPlace.fromMap(_prefs.prayerPlace).obs;

  /// What the user chose; null follows the region.
  late final methodChoice = Rxn<CalculationMethod>(_storedMethod());
  late final asrChoice = Rxn<bool>(_prefs.hanafiAsr);

  /// The phone's own zone, used with the device location.
  final phoneZone = Rxn<String>();

  Convention get _regional =>
      conventionFor(place.value.place.timeZone ?? phoneZone.value);

  CalculationMethod get method => methodChoice.value ?? _regional.method;
  bool get hanafiAsr => asrChoice.value ?? _regional.hanafiAsr;
  late final cityAdjustments = <String, Map<String, int>>{
    ..._prefs.prayerAdjustments,
  }.obs;

  /// Loaded once; empty only for the first moments of a launch.
  final cities = <City>[].obs;

  /// Farther than this from every listed city counts as no city.
  static const nearbyMetres = 100000.0;

  /// The listed city closest to the current place, or null when none is near.
  City? get adjustmentCity {
    final here = place.value.place;
    City? nearest;
    var best = nearbyMetres;
    for (final city in cities) {
      final away = Geolocator.distanceBetween(
        here.latitude,
        here.longitude,
        city.latitude,
        city.longitude,
      );
      if (away < best) {
        best = away;
        nearest = city;
      }
    }
    return nearest;
  }

  String get _adjustmentKey => adjustmentCity?.id ?? 'elsewhere';

  /// The corrections saved for the current city.
  Map<String, int> get adjustments =>
      cityAdjustments[_adjustmentKey] ?? const {};

  Future<void> loadCities() async => cities.assignAll(await City.load());

  /// Problem found by the last request for the device location.
  final locationStatus = LocationStatus.ok.obs;
  final locating = false.obs;

  CalculationMethod? _storedMethod() =>
      prayerMethods.firstWhereOrNull((m) => m.name == _prefs.prayerMethod);

  Future<void> _readZone() async => phoneZone.value = await gateway.timeZone();

  PrayerSchedule get schedule => PrayerSchedule(
    place: place.value.place,
    method: method,
    hanafiAsr: hanafiAsr,
    adjustments: Map.of(adjustments),
    utcOffset: utcOffset,
  );

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    loadCities();
    _readZone();
    refreshIfAllowed();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _readZone();
    refreshIfAllowed();
    // The clock or time zone may have changed while away.
    place.refresh();
  }

  /// Follows a traveller, without ever prompting.
  ///
  /// One medium-accuracy reading when the app opens, at most every
  /// [followEvery]; there is no background tracking. The place only changes
  /// after a real move, so small drifts do not re-plan the reminders.
  Future<void> refreshIfAllowed() async {
    if (place.value.source != PlaceSource.device) return;
    final now = clock();
    final last = _lastFollow;
    if (last != null && now.difference(last) < followEvery) return;
    _lastFollow = now;
    final result = await gateway.current(ask: false);
    if (result.status != LocationStatus.ok) return;
    final here = place.value.place;
    final moved = Geolocator.distanceBetween(
      here.latitude,
      here.longitude,
      result.latitude!,
      result.longitude!,
    );
    if (moved >= followMetres) await _setDevice(result);
  }

  static const followEvery = Duration(minutes: 10);
  static const followMetres = 1000.0;
  DateTime? _lastFollow;

  /// Asks for permission if needed. Call only from a user action.
  Future<LocationStatus> useDeviceLocation() async {
    locating.value = true;
    final result = await gateway.current();
    if (result.status == LocationStatus.ok) await _setDevice(result);
    locating.value = false;
    return locationStatus.value = result.status;
  }

  Future<void> _setDevice(LocationResult result) => _save(
    SavedPlace(
      PlaceSource.device,
      PrayerPlace(result.latitude!, result.longitude!),
    ),
  );

  Future<void> chooseCity(City city) {
    locationStatus.value = LocationStatus.ok;
    return _save(
      SavedPlace(
        PlaceSource.city,
        PrayerPlace(city.latitude, city.longitude, timeZone: city.timeZone),
        city.name,
      ),
    );
  }

  Future<void> _save(SavedPlace value) async {
    place.value = value;
    await _prefs.setPrayerPlace(value.toMap());
  }

  Future<void> setMethod(CalculationMethod value) async {
    methodChoice.value = value;
    await _prefs.setPrayerMethod(value.name);
  }

  Future<void> setHanafiAsr(bool value) async {
    asrChoice.value = value;
    await _prefs.setHanafiAsr(value);
  }

  /// Back to the method and Asr rule of the region.
  Future<void> followRegion() async {
    methodChoice.value = null;
    asrChoice.value = null;
    await _prefs.clearPrayerConvention();
  }

  static const maxAdjustment = 30;

  Future<void> setAdjustment(String prayer, int minutes) async {
    cityAdjustments[_adjustmentKey] = {
      ...adjustments,
      prayer: minutes.clamp(-maxAdjustment, maxAdjustment),
    };
    await _prefs.setPrayerAdjustments(Map.of(cityAdjustments));
  }
}
