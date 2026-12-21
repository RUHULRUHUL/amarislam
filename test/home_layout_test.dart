import 'dart:typed_data';

import 'package:amarislam/features/home/home_layout.dart';
import 'package:amarislam/features/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import 'support/app_harness.dart';

int _boxes = 0;

Future<HomeLayout> _layout([Box<dynamic>? existing]) async => HomeLayout(
  existing ?? await Hive.openBox('hl${_boxes++}', bytes: Uint8List(0)),
);

void main() {
  useAppStorage();

  test('starts with every card, in the default order', () async {
    final layout = await _layout();
    expect(layout.order, HomeCard.values);
    expect(layout.visible, HomeCard.values);
  });

  test('hiding and moving are kept for the next launch', () async {
    final box = await Hive.openBox('hl${_boxes++}', bytes: Uint8List(0));
    final layout = HomeLayout(box);
    await layout.setVisible(HomeCard.dailyHadith, false);
    await layout.move(0, HomeCard.values.length); // first card to the end
    final again = HomeLayout(box);
    expect(again.hidden, {HomeCard.dailyHadith});
    expect(again.order.last, HomeCard.nextPrayer);
    expect(again.visible, isNot(contains(HomeCard.dailyHadith)));
    expect(again.order.toSet(), HomeCard.values.toSet());
  });

  test(
    'unknown names are ignored and new cards are added at the end',
    () async {
      final box = await Hive.openBox('hl${_boxes++}', bytes: Uint8List(0));
      await box.put('homeOrder', ['quickAccess', 'gone', 'nextPrayer']);
      await box.put('homeHidden', ['gone', 'schedule']);
      final layout = HomeLayout(box);
      expect(layout.order.take(2), [HomeCard.quickAccess, HomeCard.nextPrayer]);
      expect(layout.order.toSet(), HomeCard.values.toSet());
      expect(layout.order.length, HomeCard.values.length);
      expect(layout.hidden, {HomeCard.schedule});
    },
  );

  test('reset brings everything back', () async {
    final layout = await _layout();
    await layout.setVisible(HomeCard.schedule, false);
    await layout.move(2, 0);
    await layout.reset();
    expect(layout.order, HomeCard.values);
    expect(layout.hidden, isEmpty);
  });

  testWidgets('a hidden card is not on Home and comes back when shown', (
    tester,
  ) async {
    await pumpScreen(tester, const DashboardScreen());
    final layout = Get.find<HomeLayout>();
    expect(find.text('Quick access'), findsOneWidget);
    await layout.setVisible(HomeCard.quickAccess, false);
    await tester.pump();
    expect(find.text('Quick access'), findsNothing);
    await layout.setVisible(HomeCard.quickAccess, true);
    await tester.pump();
    expect(find.text('Quick access'), findsOneWidget);
    await closeApp(tester);
  });
}
