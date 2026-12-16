import 'package:amarislam/features/tasbih/tasbih_controller.dart';
import 'package:amarislam/features/tasbih/tasbih_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/app_harness.dart';

void main() {
  useAppStorage();

  testWidgets('tapping counts, and a zikir phrase can be chosen', (
    tester,
  ) async {
    await pumpScreen(tester, const TasbihScreen());
    final controller = Get.find<TasbihController>();

    await tester.tap(find.text('Tap'));
    await tester.pump();
    expect(controller.count.value, 1);

    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(controller.count.value, 0);

    await tester.tap(find.text('Free counting').first);
    await settle(tester);
    await tester.tap(find.text('SubhanAllah'));
    await settle(tester);
    expect(controller.zikirId.value, 'zikir-subhanallah');

    await closeApp(tester);
  });
}
