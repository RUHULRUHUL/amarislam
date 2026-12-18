import 'dart:math';

/// Exponential backoff with equal jitter, used to space out retries after a
/// failed sync so clients don't hammer Firestore in lockstep (Phase 8).
///
/// For failure number n (1-based) the uncapped window is `base * 2^(n-1)`,
/// capped at [max]. Equal jitter then returns a delay in
/// `[window/2, window]`, so there is always a sensible minimum wait but no two
/// clients retry at the same instant.
class BackoffPolicy {
  BackoffPolicy({
    this.base = const Duration(minutes: 1),
    this.max = const Duration(hours: 6),
    double Function()? jitter,
  }) : _jitter = jitter ?? Random().nextDouble;

  final Duration base;
  final Duration max;

  /// Returns a value in [0, 1); injectable so tests are deterministic.
  final double Function() _jitter;

  /// Delay before the next attempt given [failureCount] consecutive failures.
  /// A non-positive count means no wait.
  Duration delayFor(int failureCount) {
    if (failureCount <= 0) return Duration.zero;
    // Clamp the exponent so `2^n` can't overflow for a stuck client.
    final exp = min(failureCount - 1, 30);
    final windowMs = min(
      base.inMilliseconds * pow(2, exp),
      max.inMilliseconds.toDouble(),
    );
    final half = windowMs / 2;
    final delayMs = half + _jitter() * half; // [half, windowMs)
    return Duration(milliseconds: delayMs.round());
  }
}
