import 'dart:async';

import 'package:amarislam/features/home/prayer_item.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeController extends GetxController {
  final PrayerController prayer = Get.find<PrayerController>();

  final prayerList = <PrayerItem>[].obs;
  final nextPrayer = Rxn<PrayerItem>();
  final countdown = Rxn<Duration>();

  /// The date at the place the times are for.
  late final today = prayer.schedule.wallClock(prayer.clock()).obs;

  Timer? _timer;
  final _workers = <Worker>[];

  @override
  void onInit() {
    super.onInit();
    update();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => update());
    for (final setting in <RxInterface<dynamic>>[
      prayer.place,
      prayer.methodChoice,
      prayer.asrChoice,
      prayer.phoneZone,
      prayer.cityAdjustments,
      prayer.cities,
    ]) {
      _workers.add(ever<dynamic>(setting, (_) => update()));
    }
  }

  /// Recalculated each time, so a new date, place, time zone or method shows
  /// at once.
  @override
  void update([List<Object>? ids, bool condition = true]) {
    final schedule = prayer.schedule;
    final now = prayer.clock();
    final here = schedule.wallClock(now);
    final times = schedule.forDay(here);
    final items = [
      for (final entry in times.prayers.entries)
        PrayerItem(key: entry.key, time: entry.value),
    ];
    final changed =
        items.length != prayerList.length ||
        items.indexed.any((e) => e.$2.time != prayerList[e.$1].time);
    if (changed) prayerList.assignAll(items);
    if (!DateUtils.isSameDay(today.value, here)) today.value = here;

    final next = schedule.next(now);
    nextPrayer.value = PrayerItem(key: next.key, time: next.time);
    countdown.value = next.remaining;
    super.update(ids, condition);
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
    IslamicCategoryModel('cat_ramadan', Icons.dark_mode_rounded, '/ramadan'),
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
    for (final worker in _workers) {
      worker.dispose();
    }
    _timer?.cancel();
    super.onClose();
  }
}
