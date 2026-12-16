import 'package:amarislam/features/prayer/location_gateway.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:get/get.dart';

/// "Dhaka" or "Your location", in the current language.
String placeLabel(SavedPlace saved) {
  if (saved.source == PlaceSource.device) return 'my_location'.tr;
  return saved.cityName[l10n.language.value.name] ?? saved.cityName['en'] ?? '';
}

/// What to tell the user when the location could not be read.
String locationMessage(LocationStatus status) => switch (status) {
  LocationStatus.ok => '',
  LocationStatus.denied => 'loc_denied'.tr,
  LocationStatus.deniedForever => 'loc_denied_forever'.tr,
  LocationStatus.serviceOff => 'loc_off'.tr,
  LocationStatus.failed => 'location_error'.tr,
};
