import 'dart:convert';

import 'package:amarislam/features/calendar/hijri_date.dart';
import 'package:flutter/services.dart';

/// A yearly date of the Hijri calendar, with where it comes from.
class IslamicEvent {
  IslamicEvent.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      month = json['month'] as int,
      day = json['day'] as int,
      days = json['days'] as int? ?? 1,
      title = (json['title'] as Map).cast<String, String>(),
      text = (json['text'] as Map).cast<String, String>(),
      references = [
        for (final r in json['references'] as List)
          (
            label: (r['label'] as Map).cast<String, String>(),
            url: r['url'] as String,
          ),
      ];

  final String id;
  final int month;
  final int day;

  /// How many days it lasts.
  final int days;
  final Map<String, String> title;
  final Map<String, String> text;
  final List<({Map<String, String> label, String url})> references;

  bool on(HijriDate date) =>
      date.month == month && date.day >= day && date.day < day + days;

  /// The next time it starts, on or after [from].
  HijriDate nextAfter(HijriDate from) {
    final passed =
        from.month > month || from.month == month && from.day >= day + days;
    return HijriDate(passed ? from.year + 1 : from.year, month, day);
  }

  static const asset = 'assets/json/islamic_events.json';

  static List<IslamicEvent> parse(String source) => [
    for (final e in json.decode(source) as List)
      IslamicEvent.fromJson(e as Map<String, dynamic>),
  ];

  static Future<List<IslamicEvent>> load() async =>
      parse(await rootBundle.loadString(asset));
}
