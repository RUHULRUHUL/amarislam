import 'dart:async';

import 'package:amarislam/app/coming_soon_screen.dart';
import 'package:amarislam/app/routes.dart';
import 'package:amarislam/app/shell_screen.dart';
import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/features/learn/learn_screen.dart';
import 'package:amarislam/features/more/more_screen.dart';
import 'package:amarislam/features/settings/settings_screen.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late StreamController<List<ConnectivityResult>> network;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    network = StreamController();
    Get.put(
      ConnectivityService(
        changes: network.stream,
        check: () async => [ConnectivityResult.wifi],
      ),
    );
  });

  tearDown(() async {
    Get.reset();
    await network.close();
  });

  Future<void> start(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(
      GetMaterialApp(
        home: home,
        getPages: Routes.pages,
        unknownRoute: Routes.unknown,
      ),
    );
    await tester.pumpAndSettle();
  }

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
    expect(find.text('Digital Tasbih'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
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
  });

  testWidgets('a link to a missing feature does not dead-end', (tester) async {
    await start(tester, shell);
    unawaited(Get.toNamed('/zakat'));
    await tester.pumpAndSettle();
    expect(find.byType(ComingSoonScreen), findsOneWidget);
  });

  test('item paths match the registered route patterns', () {
    expect(Routes.surahPath(36), '/quran/36');
    expect(Routes.hadithCategoryPath('iman'), '/hadith/category/iman');
    final names = Routes.pages.map((p) => p.name);
    expect(names, containsAll([Routes.surah, Routes.hadithCategory]));
  });
}
