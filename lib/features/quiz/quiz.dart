import 'dart:math';

import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:hive/hive.dart';

/// One multiple-choice question, drawn from a published hadith.
class QuizQuestion {
  QuizQuestion.fromJson(this.id, Map<String, dynamic> json)
    : hadithId = json['hadithId'] as String,
      question = (json['question'] as Map).cast<String, String>(),
      explanation = (json['explanation'] as Map).cast<String, String>(),
      choices = {
        for (final e in (json['choices'] as Map).entries)
          e.key as String: (e.value as List).cast<String>(),
      },
      answer = json['answer'] as int,
      approved = json['reviewStatus'] == 'approved' {
    final count = choices['en']!.length;
    if (answer < 0 ||
        answer >= count ||
        choices.values.any((c) => c.length != count)) {
      throw const FormatException('bad choices');
    }
  }

  final String id;
  final String hadithId;
  final Localized question;
  final Localized explanation;
  final Map<String, List<String>> choices;
  final int answer;
  final bool approved;

  List<String> choicesIn(String language) =>
      choices[language] ?? choices['en']!;
}

/// Questions synced from the `quizzes` collection.
class QuizRepository {
  QuizRepository(
    this._cache,
    this._engine, {
    this.showPending = false,
    Set<String> Function()? hadithIds,
  }) : _hadithIds = hadithIds;

  static const module = 'quizzes';

  final ContentCache _cache;

  /// Null when Firebase could not start; the cache still works.
  final SyncEngine? _engine;
  final bool showPending;

  /// The hadiths on the phone. A question about a removed one is not asked.
  final Set<String> Function()? _hadithIds;

  List<QuizQuestion> questions() {
    final known = _hadithIds?.call();
    final out = <QuizQuestion>[];
    for (final e in _cache.readAll(module).entries) {
      try {
        final q = QuizQuestion.fromJson(e.key, e.value);
        if (!showPending && !q.approved) continue;
        if (known != null && !known.contains(q.hadithId)) continue;
        out.add(q);
      } catch (error) {
        AppLog.error('quiz', error);
      }
    }
    return out;
  }

  Future<SyncOutcome?> refresh({bool force = false}) async =>
      _engine?.sync(module, force: force);
}

/// Up to [length] questions in random order, each with shuffled choices.
class QuizSession {
  QuizSession(List<QuizQuestion> pool, {int length = 10, Random? random}) {
    final rng = random ?? Random();
    questions = ([...pool]..shuffle(rng)).take(length).toList();
    _orders = [
      for (final q in questions)
        List.generate(q.choices['en']!.length, (i) => i)..shuffle(rng),
    ];
  }

  late final List<QuizQuestion> questions;
  late final List<List<int>> _orders;
  int index = 0;
  int score = 0;

  /// The position picked on screen, null until the user answers.
  int? picked;

  bool get finished => index >= questions.length;
  QuizQuestion get current => questions[index];

  List<String> choices(String language) {
    final all = current.choicesIn(language);
    return [for (final i in _orders[index]) all[i]];
  }

  int get correct => _orders[index].indexOf(current.answer);

  void pick(int position) {
    if (picked != null) return;
    picked = position;
    if (position == correct) score++;
  }

  void next() {
    if (picked == null) return;
    picked = null;
    index++;
  }
}

/// Finished quizzes, kept on the phone in `progressBox`.
class QuizHistory {
  QuizHistory(this._box, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const _key = 'quiz_history';
  static const _keep = 100;

  final Box<dynamic> _box;
  final DateTime Function() _now;

  /// Oldest first.
  List<({DateTime at, int score, int total})> get all => [
    for (final e in _box.get(_key, defaultValue: const []) as List)
      (
        at: DateTime.fromMillisecondsSinceEpoch(e['at'] as int),
        score: e['score'] as int,
        total: e['total'] as int,
      ),
  ];

  Future<void> add(int score, int total) {
    final list = [
      ..._box.get(_key, defaultValue: const []) as List,
      {'at': _now().millisecondsSinceEpoch, 'score': score, 'total': total},
    ];
    if (list.length > _keep) list.removeRange(0, list.length - _keep);
    return _box.put(_key, list);
  }

  /// Days in a row with a finished quiz, ending today or yesterday.
  int get streak {
    int day(DateTime d) =>
        DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final days = {for (final r in all) day(r.at)};
    var d = day(_now());
    if (!days.contains(d)) d--;
    var count = 0;
    while (days.contains(d)) {
      count++;
      d--;
    }
    return count;
  }
}
