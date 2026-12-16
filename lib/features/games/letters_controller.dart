import 'dart:math';

import 'package:amarislam/features/games/games_store.dart';
import 'package:amarislam/features/games/letter.dart';
import 'package:get/get.dart';

/// Which way a question is asked. Both are answered by tapping an option, so
/// the game never needs a drag or a trace.
enum QuizMode { glyphToName, nameToGlyph }

/// One multiple-choice question: the [answer] letter among [options].
class Question {
  const Question({
    required this.mode,
    required this.answer,
    required this.options,
  });

  final QuizMode mode;
  final ArabicLetter answer;
  final List<ArabicLetter> options;
}

class LettersController extends GetxController {
  LettersController(this._store, {Random? random})
    : _random = random ?? Random();

  final GamesStore _store;
  final Random _random;

  static const optionCount = 4;
  static const dailyLength = 10;

  final letters = <ArabicLetter>[].obs;
  final question = Rxn<Question>();
  final points = 0.obs;
  final masteredCount = 0.obs;

  /// Right answers so far in the current round.
  final roundScore = 0.obs;
  final roundTotal = 0.obs;

  /// Set while the chosen option is shown as right or wrong.
  final answered = Rxn<ArabicLetter>();
  final lastCorrect = false.obs;

  bool _dailyRound = false;

  @override
  void onInit() {
    super.onInit();
    _refreshTotals();
    load();
  }

  Future<void> load() async {
    letters.assignAll(await ArabicLetter.load());
    _refreshTotals();
  }

  bool get dailyDoneToday => _store.dailyDoneToday;
  int boxOf(ArabicLetter letter) => _store.boxOf(letter.id);

  void _refreshTotals() {
    points.value = _store.points;
    masteredCount.value = _store.masteredCount(letters.map((l) => l.id));
  }

  /// Starts an open practice round that draws the weakest letters first.
  void startPractice() {
    _dailyRound = false;
    roundScore.value = 0;
    roundTotal.value = 0;
    _refreshTotals();
    _next();
  }

  /// Starts the once-a-day round of [dailyLength] questions.
  void startDaily() {
    _dailyRound = true;
    roundScore.value = 0;
    roundTotal.value = 0;
    _refreshTotals();
    _next();
  }

  bool get roundOver => _dailyRound && roundTotal.value >= dailyLength;

  /// Picks the next letter at random from the lowest non-empty Leitner box,
  /// so the least-known letters always come back first.
  ArabicLetter _pickLetter() {
    final lowest = letters
        .map((l) => _store.boxOf(l.id))
        .reduce((a, b) => a < b ? a : b);
    final weakest = letters.where((l) => _store.boxOf(l.id) == lowest).toList();
    return weakest[_random.nextInt(weakest.length)];
  }

  void _next() {
    answered.value = null;
    if (roundOver || letters.isEmpty) return;
    final answer = _pickLetter();
    final others = letters.where((l) => l.id != answer.id).toList()
      ..shuffle(_random);
    final options = [answer, ...others.take(optionCount - 1)]..shuffle(_random);
    question.value = Question(
      mode: _random.nextBool() ? QuizMode.glyphToName : QuizMode.nameToGlyph,
      answer: answer,
      options: options,
    );
  }

  /// Returns true when the tapped option was the answer.
  Future<bool> choose(ArabicLetter option) async {
    final current = question.value;
    if (current == null || answered.value != null) return false;
    final correct = option.id == current.answer.id;
    answered.value = option;
    lastCorrect.value = correct;
    roundTotal.value++;
    if (correct) roundScore.value++;
    await _store.record(current.answer.id, correct: correct);
    _refreshTotals();
    return correct;
  }

  /// Moves on after an answer has been shown.
  Future<void> advance() async {
    if (_dailyRound && roundTotal.value >= dailyLength) {
      await _store.markDailyDone();
      question.value = null;
      answered.value = null;
      return;
    }
    _next();
  }

  Future<void> resetProgress() async {
    await _store.resetProgress(letters.map((l) => l.id));
    _refreshTotals();
  }
}
