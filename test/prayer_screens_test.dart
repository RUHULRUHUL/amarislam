import 'package:amarislam/features/calendar/calendar_screen.dart';
import 'package:amarislam/features/prayer/location_gateway.dart';
import 'package:amarislam/features/prayer/prayer_screen.dart';
import 'package:amarislam/features/qibla/qibla_controller.dart';
import 'package:amarislam/features/qibla/qibla_screen.dart';
import 'package:amarislam/features/ramadan/fasting_store.dart';
import 'package:amarislam/features/ramadan/ramadan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/app_harness.dart';

void main() {
  useAppStorage();

  testWidgets('a refused permission offers a city, which changes the place', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const PrayerScreen(),
      location: FakeLocation(LocationStatus.denied),
    );
    expect(find.text('Dhaka'), findsOneWidget);
    await tester.tap(find.text('Use my location'));
    await settle(tester);
    expect(find.textContaining('permission was not given'), findsOneWidget);
    await tester.tap(find.text('Choose city'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'sylh');
    await settle(tester);
    await tester.tap(find.text('Sylhet'));
    await settle(tester);
    expect(find.text('Sylhet'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('opening prayer times never asks for location', (tester) async {
    final location = FakeLocation();
    await pumpScreen(tester, const PrayerScreen(), location: location);
    expect(location.asked, 0);
    await closeApp(tester);
  });

  testWidgets('Qibla without a compass shows the bearing', (tester) async {
    await pumpScreen(tester, const Scaffold());
    Get.put(QiblaController(compass: const FakeCompass(available: false)));
    Get.to(() => const QiblaScreen());
    await settle(tester);
    expect(find.textContaining('no working compass'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a fast can be marked for today', (tester) async {
    await pumpScreen(tester, const RamadanScreen());
    await tester.tap(find.text('Fasted'));
    await settle(tester);
    expect(Get.find<FastingStore>().records.single.status, FastStatus.fasted);
    await closeApp(tester);
  });

  testWidgets('the calendar shows the Hijri month and an event source', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const CalendarScreen(),
      size: const Size(390, 844),
    );
    // 11 December 2026 is in Rajab 1448.
    expect(find.textContaining('Rajab 1448'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Ramadan begins'), 200);
    await tester.tap(find.text('Ramadan begins'));
    await settle(tester);
    expect(find.text('References'), findsOneWidget);
    await closeApp(tester);
  });
}
