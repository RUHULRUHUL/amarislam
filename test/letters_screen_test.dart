import 'package:amarislam/app/app.dart';
import 'package:amarislam/features/games/letter_quiz_screen.dart';
import 'package:amarislam/features/games/letters_controller.dart';
import 'package:amarislam/features/games/letters_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/app_harness.dart';

void main() {
  useAppStorage();

  testWidgets('the alphabet loads and a tapped answer scores a point', (
    tester,
  ) async {
    await pumpScreen(tester, const LettersScreen());
    final controller = Get.find<LettersController>();
    await tester.runAsync(controller.load);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.letters, hasLength(28));
    expect(find.text('Arabic Letters'), findsOneWidget);
    expect(find.text('Alif'), findsWidgets);

    // The quiz runs on the same, already-loaded controller.
    controller.startPractice();
    await tester.pumpWidget(const MyApp(home: LetterQuizScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final question = controller.question.value!;
    final label = question.mode == QuizMode.glyphToName
        ? question.answer.nameIn('en')
        : question.answer.glyph;
    await tester.tap(find.text(label).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(controller.roundScore.value, 1);
    expect(find.text('Next'), findsOneWidget);
    await closeApp(tester);
  });
}
