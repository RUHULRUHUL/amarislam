import 'package:amarislam/features/games/games_store.dart';
import 'package:amarislam/features/games/letter.dart';
import 'package:amarislam/features/games/letters_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var n = 0;
  Future<GamesStore> newStore() async =>
      GamesStore(await Hive.openBox('games_t${n++}', bytes: Uint8List(0)));

  Future<LettersController> make(GamesStore store) async {
    final c = LettersController(store)..onInit();
    await c.load();
    return c;
  }

  test('all 28 letters load with a name in each language', () async {
    final letters = await ArabicLetter.load();
    expect(letters, hasLength(28));
    for (final l in letters) {
      for (final lang in ['en', 'bn', 'ar']) {
        expect(l.nameIn(lang), isNotEmpty, reason: l.id);
      }
    }
  });

  test('a right answer earns points and moves the letter up a box', () async {
    final store = await newStore();
    final c = await make(store);
    c.startPractice();
    final answer = c.question.value!.answer;
    expect(store.boxOf(answer.id), 0);
    final ok = await c.choose(answer);
    expect(ok, isTrue);
    expect(store.boxOf(answer.id), 1);
    expect(c.points.value, 10);
  });

  test('a wrong answer earns nothing and does not go below zero', () async {
    final c = await make(await newStore());
    c.startPractice();
    final q = c.question.value!;
    final wrong = q.options.firstWhere((o) => o.id != q.answer.id);
    final ok = await c.choose(wrong);
    expect(ok, isFalse);
    expect(c.points.value, 0);
    expect(c.boxOf(q.answer), 0);
  });

  test('a second choice in the same question is ignored', () async {
    final c = await make(await newStore());
    c.startPractice();
    final q = c.question.value!;
    await c.choose(q.answer);
    final again = await c.choose(q.options.first);
    expect(again, isFalse);
    expect(c.roundTotal.value, 1);
  });

  test('every question offers four options including the answer', () async {
    final c = await make(await newStore());
    c.startPractice();
    for (var i = 0; i < 20; i++) {
      final q = c.question.value!;
      expect(q.options, hasLength(LettersController.optionCount));
      expect(q.options.map((o) => o.id), contains(q.answer.id));
      expect(q.options.map((o) => o.id).toSet(), hasLength(q.options.length));
      await c.choose(q.answer);
      await c.advance();
    }
  });

  test('the weakest letters are asked first', () async {
    final store = await newStore();
    final c = await make(store);
    // Master every letter but one.
    final weak = c.letters.last;
    for (final l in c.letters) {
      if (l.id == weak.id) continue;
      for (var i = 0; i < GamesStore.mastered; i++) {
        await store.record(l.id, correct: true);
      }
    }
    c.startPractice();
    // The lone unmastered letter should surface quickly.
    var seen = false;
    for (var i = 0; i < 6 && !seen; i++) {
      if (c.question.value!.answer.id == weak.id) seen = true;
      await c.choose(c.question.value!.answer);
      await c.advance();
    }
    expect(seen, isTrue);
  });

  test('the daily round is ten questions and locks for the day', () async {
    final store = await newStore();
    final c = await make(store);
    expect(c.dailyDoneToday, isFalse);
    c.startDaily();
    var guard = 0;
    while (c.question.value != null && guard++ < 50) {
      await c.choose(c.question.value!.answer);
      await c.advance();
    }
    expect(c.roundTotal.value, LettersController.dailyLength);
    expect(store.dailyDoneToday, isTrue);
  });

  test('mastered count and reset', () async {
    final store = await newStore();
    final c = await make(store);
    final first = c.letters.first;
    for (var i = 0; i < GamesStore.mastered; i++) {
      await store.record(first.id, correct: true);
    }
    c.startPractice(); // refreshes totals
    expect(c.masteredCount.value, 1);
    await c.resetProgress();
    expect(c.masteredCount.value, 0);
    expect(c.points.value, 0);
  });
}
