import 'dart:convert';

import 'package:flutter/services.dart';

/// A city the user can pick instead of sharing their location.
class City {
  City.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = (json['name'] as Map).cast<String, String>(),
      latitude = (json['lat'] as num).toDouble(),
      longitude = (json['lng'] as num).toDouble(),
      timeZone = json['tz'] as String;

  final String id;
  final Map<String, String> name;
  final double latitude;
  final double longitude;
  final String timeZone;

  String nameIn(String language) => name[language] ?? name['en']!;

  static const asset = 'assets/json/cities.json';

  static List<City> parse(String source) => [
    for (final c in json.decode(source) as List)
      City.fromJson(c as Map<String, dynamic>),
  ];

  static Future<List<City>> load() async =>
      parse(await rootBundle.loadString(asset));
}
