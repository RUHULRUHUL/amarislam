import 'package:adhan/adhan.dart';

/// The calculation method and Asr rule usually followed in a region.
typedef Convention = ({CalculationMethod method, bool hanafiAsr});

const _southAsia = {
  'Asia/Dhaka',
  'Asia/Karachi',
  'Asia/Kolkata',
  'Asia/Calcutta',
  'Asia/Kabul',
  'Asia/Kathmandu',
  'Asia/Katmandu',
};

const _byZone = {
  'Asia/Riyadh': CalculationMethod.umm_al_qura,
  'Asia/Aden': CalculationMethod.umm_al_qura,
  'Asia/Dubai': CalculationMethod.dubai,
  'Asia/Qatar': CalculationMethod.qatar,
  'Asia/Kuwait': CalculationMethod.kuwait,
  'Africa/Cairo': CalculationMethod.egyptian,
  'Asia/Tehran': CalculationMethod.tehran,
  'Europe/Istanbul': CalculationMethod.turkey,
  'Asia/Istanbul': CalculationMethod.turkey,
  'Asia/Singapore': CalculationMethod.singapore,
  'Asia/Kuala_Lumpur': CalculationMethod.singapore,
  'Asia/Kuching': CalculationMethod.singapore,
  'Asia/Brunei': CalculationMethod.singapore,
  'Asia/Jakarta': CalculationMethod.singapore,
  'Asia/Pontianak': CalculationMethod.singapore,
  'Asia/Makassar': CalculationMethod.singapore,
  'Asia/Jayapura': CalculationMethod.singapore,
};

/// United States and Canada.
const _northAmerica = {
  'America/New_York',
  'America/Detroit',
  'America/Chicago',
  'America/Denver',
  'America/Boise',
  'America/Phoenix',
  'America/Los_Angeles',
  'America/Anchorage',
  'America/Juneau',
  'Pacific/Honolulu',
  'America/Toronto',
  'America/Montreal',
  'America/Halifax',
  'America/Moncton',
  'America/St_Johns',
  'America/Winnipeg',
  'America/Regina',
  'America/Edmonton',
  'America/Vancouver',
  'America/Whitehorse',
};

/// [timeZone] is an IANA name. When it is unknown the app keeps the Bangladesh
/// convention it was first built with.
Convention conventionFor(String? timeZone) {
  if (timeZone == null || _southAsia.contains(timeZone)) {
    return (method: CalculationMethod.karachi, hanafiAsr: true);
  }
  final method =
      _byZone[timeZone] ??
      (_northAmerica.contains(timeZone) ||
              timeZone.startsWith('America/Indiana/')
          ? CalculationMethod.north_america
          : CalculationMethod.muslim_world_league);
  return (method: method, hanafiAsr: false);
}
