import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:amarislam/features/quiz/quiz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

List<Map<String, dynamic>> questions() => [
  for (final q
      in jsonDecode(File('tool/quiz_questions.json').readAsStringSync())
          as List)
    q as Map<String, dynamic>,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<QuizQuestion> parsed() => [
    for (final q in questions()) QuizQuestion.fromJson(q['id'] as String, q),
  ];

  test('every written question is complete in English and Bangla', () {
    final all = parsed();
    expect(all, hasLength(28));
    for (final q in all) {
      for (final language in ['en', 'bn']) {
        expect(q.question[language], isNotEmpty, reason: q.id);
        expect(q.explanation[language], isNotEmpty, reason: q.id);
        expect(q.choices[language]!.toSet(), hasLength(4), reason: q.id);
      }
    }
  });

  test('shuffled choices keep the right answer and score it', () {
    final session = QuizSession(parsed(), random: Random(1));
    expect(session.questions, hasLength(10));
    var expected = 0;
    while (!session.finished) {
      final q = session.current;
      expect(
        session.choices('en')[session.correct],
        q.choices['en']![q.answer],
      );
      final right = session.index.isEven;
      if (right) expected++;
      session.pick(right ? session.correct : (session.correct + 1) % 4);
      // A second tap changes nothing.
      session.pick(session.correct);
      session.next();
    }
    expect(session.score, expected);
  });

  test('pending and orphaned questions are left out', () async {
    final cache = ContentCache(
      await Hive.openBox('quiz_t', bytes: Uint8List(0)),
    );
    final two = questions().take(2).toList();
    await cache.apply(QuizRepository.module, [
      for (final q in two) RemoteRecord(q['id'] as String, q),
      const RemoteRecord('broken', {'question': 1}),
    ]);
    expect(QuizRepository(cache, null).questions(), isEmpty);
    expect(
      QuizRepository(cache, null, showPending: true).questions(),
      hasLength(2),
    );
    expect(
      QuizRepository(
        cache,
        null,
        showPending: true,
        hadithIds: () => {two.first['hadithId'] as String},
      ).questions(),
      hasLength(1),
    );
  });

  test('history gives the streak of days in a row', () async {
    var now = DateTime(2026, 1, 1, 23);
    final history = QuizHistory(
      await Hive.openBox('quiz_h', bytes: Uint8List(0)),
      now: () => now,
    );
    expect(history.streak, 0);
    await history.add(5, 10);
    now = DateTime(2026, 1, 2, 1);
    expect(history.streak, 1);
    await history.add(7, 10);
    expect(history.streak, 2);
    expect(history.all.last.score, 7);
    now = DateTime(2026, 1, 4);
    expect(history.streak, 0);
  });
}
