import 'dart:async';

import 'package:amarislam/data/sync/backoff.dart';
import 'package:amarislam/data/sync/request_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RequestCoordinator', () {
    test('concurrent calls for one key run the task only once', () async {
      final c = RequestCoordinator();
      final gate = Completer<int>();
      var runs = 0;
      Future<int> task() {
        runs++;
        return gate.future;
      }

      final a = c.run('hadiths', task);
      final b = c.run('hadiths', task);
      expect(c.isRunning('hadiths'), isTrue);

      gate.complete(42);
      expect(await a, 42);
      expect(await b, 42);
      expect(runs, 1); // merged
      expect(c.isRunning('hadiths'), isFalse); // freed after settle
    });

    test('different keys run independently', () async {
      final c = RequestCoordinator();
      var runs = 0;
      Future<String> task(String v) async {
        runs++;
        return v;
      }

      final a = c.run('hadiths', () => task('h'));
      final b = c.run('quizzes', () => task('q'));
      expect(await a, 'h');
      expect(await b, 'q');
      expect(runs, 2);
    });

    test('a fresh call after completion runs again', () async {
      final c = RequestCoordinator();
      var runs = 0;
      Future<int> task() async => ++runs;

      expect(await c.run('k', task), 1);
      expect(await c.run('k', task), 2);
    });

    test('failure propagates to all awaiters and frees the key', () async {
      final c = RequestCoordinator();
      final gate = Completer<int>();
      final a = c.run('k', () => gate.future);
      final b = c.run('k', () => gate.future);
      // Attach expectations before completing, so the shared error is handled.
      final expectA = expectLater(a, throwsStateError);
      final expectB = expectLater(b, throwsStateError);

      gate.completeError(StateError('boom'));
      await expectA;
      await expectB;
      expect(c.isRunning('k'), isFalse);

      // retry works after a failure
      expect(await c.run('k', () async => 7), 7);
    });
  });

  group('BackoffPolicy (equal jitter)', () {
    test('no delay for a non-positive failure count', () {
      final b = BackoffPolicy(jitter: () => 0.0);
      expect(b.delayFor(0), Duration.zero);
      expect(b.delayFor(-3), Duration.zero);
    });

    test('exponential growth at the low end of the jitter range', () {
      final b = BackoffPolicy(
        base: const Duration(minutes: 1),
        max: const Duration(hours: 6),
        jitter: () => 0.0, // lower bound = window / 2
      );
      expect(b.delayFor(1), const Duration(seconds: 30)); // 1m/2
      expect(b.delayFor(2), const Duration(minutes: 1)); // 2m/2
      expect(b.delayFor(3), const Duration(minutes: 2)); // 4m/2
    });

    test('upper jitter bound stays below the window', () {
      final b = BackoffPolicy(
        base: const Duration(minutes: 1),
        jitter: () => 0.999999,
      );
      final d = b.delayFor(2); // window = 2m, range [1m, 2m)
      expect(d.inSeconds, greaterThanOrEqualTo(60));
      expect(d.inSeconds, lessThanOrEqualTo(120));
    });

    test('caps at max and never overflows for a stuck client', () {
      final b = BackoffPolicy(
        base: const Duration(minutes: 1),
        max: const Duration(hours: 6),
        jitter: () => 0.0,
      );
      expect(
        b.delayFor(1000),
        const Duration(hours: 3),
      ); // capped window 6h / 2
      final hi = BackoffPolicy(
        base: const Duration(minutes: 1),
        max: const Duration(hours: 6),
        jitter: () => 0.9999,
      ).delayFor(1000);
      expect(hi.inMinutes, lessThanOrEqualTo(360));
    });
  });
}
