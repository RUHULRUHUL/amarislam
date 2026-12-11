// The reader remembers where the user stopped and opens there again.
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/quran/models/surah_model.dart';
import 'package:amarislam/features/quran/quran_search_screen.dart';
import 'package:amarislam/features/quran/reading_store.dart';
import 'package:amarislam/features/quran/surah_detail_screen.dart';
import 'package:amarislam/features/quran/widgets/ayah_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'support/app_harness.dart';

final _baqarah = Surah(
  number: 2,
  nameArabic: 'البقرة',
  nameBangla: 'আল-বাকারা',
  nameEnglish: 'Al-Baqarah',
  revelationType: 'Madani',
  numberOfAyahs: 286,
  searchKeywords: const [],
);

/// Verse number of the first tile whose top is on screen.
int _topVerse(WidgetTester tester) {
  final tiles = find.byType(AyahTile).evaluate().toList();
  final onScreen = [
    for (final e in tiles)
      if (tester.getTopLeft(find.byWidget(e.widget)).dy >= 40)
        (e.widget as AyahTile).ayah.numberInSurah,
  ]..sort();
  return onScreen.first;
}

Future<void> _scroll(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.fling(
      find.byType(ScrollablePositionedList),
      const Offset(0, -500),
      2000,
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  useAppStorage();

  testWidgets('clearing the search while it is loading stops the spinner', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const QuranSearchScreen(),
      size: const Size(390, 844),
    );
    await tester.enterText(find.byType(TextField), 'mercy');
    // The index is still being built after the typing pause.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingView), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingView), findsNothing);
    await closeApp(tester);
  });

  testWidgets('the last position follows every scroll', (tester) async {
    await pumpScreen(
      tester,
      SurahDetailScreen(surah: _baqarah),
      size: const Size(390, 844),
    );
    final store = Get.find<ReadingStore>();

    await _scroll(tester, 3);
    await tester.pump(const Duration(seconds: 3));
    final first = store.lastRead!;
    expect((first.$2 - _topVerse(tester)).abs(), lessThanOrEqualTo(1));

    await _scroll(tester, 5);
    await tester.pump(const Duration(seconds: 3));
    final second = store.lastRead!;
    expect(second.$2, greaterThan(first.$2));
    expect((second.$2 - _topVerse(tester)).abs(), lessThanOrEqualTo(1));
    expect(store.readToday, greaterThan(1));
    await closeApp(tester);
  });

  testWidgets('leaving before the pause still saves the position', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      SurahDetailScreen(surah: _baqarah, initialAyah: 100),
      size: const Size(390, 844),
    );
    expect(_topVerse(tester), 100);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(Get.find<ReadingStore>().lastRead, (2, 100));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await closeApp(tester);
  });

  testWidgets('leaving right after scrolling saves the new position', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      SurahDetailScreen(surah: _baqarah, initialAyah: 100),
      size: const Size(390, 844),
    );
    await tester.pump(const Duration(seconds: 3));
    final store = Get.find<ReadingStore>();
    await _scroll(tester, 2);
    final top = _topVerse(tester);
    expect(top, greaterThan(101));
    await closeApp(tester);
    expect((store.lastRead!.$2 - top).abs(), lessThanOrEqualTo(1));
  });

  testWidgets('a verse marked by hand is not overwritten', (tester) async {
    await pumpScreen(
      tester,
      SurahDetailScreen(surah: _baqarah, initialAyah: 100),
      size: const Size(390, 844),
    );
    await tester.pump(const Duration(seconds: 3));
    final store = Get.find<ReadingStore>();
    final tiles = find.byType(AyahTile);
    final second = tester.widget<AyahTile>(tiles.at(1));
    second.onAction(AyahAction.lastRead);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await closeApp(tester);
    expect(store.lastRead, (2, second.ayah.numberInSurah));
  });
}
