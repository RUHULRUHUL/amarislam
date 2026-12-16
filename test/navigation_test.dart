import 'dart:async';

import 'package:amarislam/app/coming_soon_screen.dart';
import 'package:amarislam/app/routes.dart';
import 'package:amarislam/app/shell_screen.dart';
import 'package:amarislam/features/learn/learn_screen.dart';
import 'package:amarislam/features/more/more_screen.dart';
import 'package:amarislam/features/settings/settings_screen.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/app_harness.dart';

void main() {
  useAppStorage();

  late StreamController<List<ConnectivityResult>> network;
  setUp(() => network = StreamController.broadcast());
  tearDown(() => network.close());

  Future<void> start(WidgetTester tester, Widget home) =>
      pumpScreen(tester, home, network: network.stream);

  // Stand-ins for Home, Quran and Explore, which load assets and timers.
  const shell = BottomNavScreen(
    pages: [
      Text('home page'),
      Text('quran page'),
      Text('explore page'),
      LearnScreen(),
      MoreScreen(),
    ],
  );

  testWidgets('every tab opens', (tester) async {
    await start(tester, shell);
    expect(find.text('home page'), findsOneWidget);

    await tester.tap(find.text('Quran'));
    await tester.pumpAndSettle();
    expect(find.text('quran page'), findsOneWidget);

    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(find.text('Salah (Prayer)'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('offline banner follows the network', (tester) async {
    await start(tester, shell);
    expect(find.text('You are offline'), findsNothing);

    network.add([ConnectivityResult.none]);
    await tester.pumpAndSettle();
    expect(find.text('You are offline'), findsOneWidget);

    network.add([ConnectivityResult.mobile]);
    await tester.pumpAndSettle();
    expect(find.text('You are offline'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('a link to a missing feature does not dead-end', (tester) async {
    await start(tester, shell);
    unawaited(Get.toNamed('/not-a-real-feature'));
    await tester.pumpAndSettle();
    expect(find.byType(ComingSoonScreen), findsOneWidget);
    await closeApp(tester);
  });

  test('item paths match the registered route patterns', () {
    expect(Routes.surahPath(36), '/quran/36');
    expect(Routes.hadithCategoryPath('iman'), '/hadith/category/iman');
    final names = Routes.pages.map((p) => p.name);
    expect(names, containsAll([Routes.surah, Routes.hadithCategory]));
  });
}
