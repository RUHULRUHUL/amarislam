import 'package:flutter/material.dart';

class PrayerItem {
  /// Translation key: fajr, dhuhr, asr, maghrib or isha.
  final String key;
  final DateTime time;

  const PrayerItem({required this.key, required this.time});
}

class IslamicCategoryModel {
  /// Translation key of the title; the subtitle is `<key>_sub`.
  final String key;
  final IconData icon;
  final String route;

  const IslamicCategoryModel(this.key, this.icon, this.route);
}
