import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:amarislam/features/home/prayer_item.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeController extends GetxController {
  /// [clock] and [utcOffset] are for tests.
  HomeController({DateTime Function()? clock, this.utcOffset})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Duration? utcOffset;

  // Demo location: Dhaka
  final Coordinates coordinates = Coordinates(23.8103, 90.4125);
  final prayerList = <PrayerItem>[].obs;
  final nextPrayer = Rxn<PrayerItem>();
  final countdown = Rxn<Duration>();
  late final today = _clock().obs;

  Timer? _timer;
  DateTime? _loadedDate;

  @override
  void onInit() {
    super.onInit();
    loadPrayerTimes();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      // Date change হলে prayer times আবার calculate করো
      final now = _clock();

      if (_loadedDate == null || !DateUtils.isSameDay(now, _loadedDate)) {
        loadPrayerTimes();
      } else {
        updateNextPrayer();
      }
    });
  }

  PrayerTimes _timesFor(DateTime day) {
    final params = CalculationMethod.karachi.getParameters();
    params.madhab = Madhab.hanafi;
    return PrayerTimes(
      coordinates,
      DateComponents.from(day),
      params,
      utcOffset: utcOffset,
    );
  }

  void loadPrayerTimes() {
    final now = _clock();
    final times = _timesFor(now);

    prayerList.assignAll([
      PrayerItem(key: 'fajr', time: times.fajr),
      PrayerItem(key: 'dhuhr', time: times.dhuhr),
      PrayerItem(key: 'asr', time: times.asr),
      PrayerItem(key: 'maghrib', time: times.maghrib),
      PrayerItem(key: 'isha', time: times.isha),
    ]);

    today.value = now;
    _loadedDate = DateUtils.dateOnly(now);

    updateNextPrayer();
  }

  void updateNextPrayer() {
    final now = _clock();

    // আজকের যে নামাজের সময় এখনো আসেনি, সেটি খুঁজবে
    // আজকের সব নামাজের সময় চলে গেলে আগামীকালের ফজর
    final next =
        prayerList.firstWhereOrNull((p) => p.time.isAfter(now)) ??
        PrayerItem(
          key: 'fajr',
          time: _timesFor(now.add(const Duration(days: 1))).fajr,
        );

    nextPrayer.value = next;
    countdown.value = next.time.difference(now);
  }

  //quick access items
  static const categories = [
    IslamicCategoryModel('cat_quran', Icons.menu_book_rounded, '/quran'),
    IslamicCategoryModel(
      'cat_dua',
      Icons.volunteer_activism_rounded,
      '/content/duas',
    ),
    IslamicCategoryModel('cat_namaz', Icons.mosque_rounded, '/content/salah'),
    IslamicCategoryModel('cat_qibla', Icons.explore_rounded, '/qiblaScreen'),
    IslamicCategoryModel('cat_hadith', Icons.auto_stories_rounded, '/hadith'),
    IslamicCategoryModel('cat_tasbih', Icons.radio_button_checked, '/tasbih'),
    IslamicCategoryModel('cat_history', Icons.history_edu_rounded, '/history'),
    IslamicCategoryModel('cat_dream', Icons.nightlight_round, '/dream'),
    IslamicCategoryModel(
      'cat_names',
      Icons.auto_awesome_rounded,
      '/content/names',
    ),
    IslamicCategoryModel(
      'cat_calendar',
      Icons.calendar_month_rounded,
      '/calendar',
    ),
    IslamicCategoryModel('cat_zakat', Icons.calculate_rounded, '/zakat'),
    IslamicCategoryModel(
      'cat_amal',
      Icons.check_circle_outline_rounded,
      '/daily-amal',
    ),
    IslamicCategoryModel('cat_quiz', Icons.quiz_rounded, '/quiz'),
    IslamicCategoryModel('cat_hajj', Icons.flight_rounded, '/content/hajj'),
    IslamicCategoryModel('cat_audio', Icons.headphones_rounded, '/audio'),
    IslamicCategoryModel(
      'cat_quotes',
      Icons.format_quote_rounded,
      '/content/quotes',
    ),
  ];

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
