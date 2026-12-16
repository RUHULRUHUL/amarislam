import 'package:hijri/hijri_calendar.dart';

/// A date in the Hijri calendar, converted with the Umm al-Qura tables and then
/// shifted by the user's correction for the local moon sighting.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  /// [offset] is days added to the calculated date, from -2 to +2.
  factory HijriDate.of(DateTime gregorian, {int offset = 0}) {
    final h = HijriCalendar.fromDate(
      DateTime(gregorian.year, gregorian.month, gregorian.day + offset),
    );
    return HijriDate(h.hYear, h.hMonth, h.hDay);
  }

  final int year;
  final int month;
  final int day;

  /// Years the tables cover safely.
  static const firstYear = 1400;
  static const lastYear = 1499;

  DateTime toGregorian({int offset = 0}) {
    final g = HijriCalendar().hijriToGregorian(year, month, day);
    return DateTime(g.year, g.month, g.day - offset);
  }

  static int daysIn(int year, int month) =>
      HijriCalendar().getDaysInMonth(year, month);

  /// The first day of the month [months] after this one.
  HijriDate monthStart([int months = 0]) {
    final index = year * 12 + month - 1 + months;
    return HijriDate(index ~/ 12, index % 12 + 1, 1);
  }

  /// Translation key of the month name.
  String get monthKey => 'hijri_$month';

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year-$month-$day';
}
