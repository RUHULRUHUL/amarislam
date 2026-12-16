import 'package:amarislam/features/prayer/city.dart';
import 'package:amarislam/features/prayer/location_gateway.dart';
import 'package:amarislam/features/prayer/place_label.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shows which location is used and lets the user change it. A problem with
/// the device location is explained here, next to the ways out of it.
class LocationCard extends StatelessWidget {
  const LocationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final prayer = Get.find<PrayerController>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Obx(() {
          final saved = prayer.place.value;
          final status = prayer.locationStatus.value;
          final colors = context.colors;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on_rounded, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      placeLabel(saved),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              if (saved.source == PlaceSource.fallback)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'loc_default'.tr,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
              if (status != LocationStatus.ok)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    locationMessage(status),
                    style: TextStyle(color: colors.error),
                  ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: prayer.locating.value
                        ? null
                        : prayer.useDeviceLocation,
                    icon: const Icon(Icons.my_location_rounded),
                    label: Text(
                      prayer.locating.value
                          ? 'locating'.tr
                          : 'use_my_location'.tr,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => chooseCity(context),
                    icon: const Icon(Icons.location_city_rounded),
                    label: Text('choose_city'.tr),
                  ),
                  if (status == LocationStatus.deniedForever ||
                      status == LocationStatus.serviceOff)
                    TextButton(
                      onPressed: () => prayer.gateway.openSettings(status),
                      child: Text('open_settings'.tr),
                    ),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// Lets the user pick a city and applies it.
Future<void> chooseCity(BuildContext context) async {
  final prayer = Get.find<PrayerController>();
  if (prayer.cities.isEmpty) await prayer.loadCities();
  if (!context.mounted) return;
  final picked = await showDialog<City>(
    context: context,
    builder: (context) => _CityPicker(prayer.cities),
  );
  if (picked != null) await prayer.chooseCity(picked);
}

/// A searchable list; a name in any of the three languages matches.
class _CityPicker extends StatefulWidget {
  const _CityPicker(this.cities);

  final List<City> cities;

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final matches = [
      for (final city in widget.cities)
        if (city.name.values.any((n) => n.toLowerCase().contains(_query))) city,
    ];
    return Dialog(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                labelText: 'choose_city'.tr,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: matches.length,
              itemBuilder: (context, i) => ListTile(
                title: Text(matches[i].nameIn(l10n.language.value.name)),
                onTap: () => Navigator.pop(context, matches[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
