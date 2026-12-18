import 'dart:async';

/// Merges simultaneous requests for the same key into a single execution.
///
/// If several callers ask to sync the same module at once (e.g. a rebuild or
/// several widgets), only the first starts the work; the rest await the same
/// in-flight [Future]. Once it settles the key is freed, so a later call runs
/// fresh. This is the guard behind "no Firestore query inside build() or any
/// repeated widget" (Phase 8): repeated calls collapse to one round trip.
class RequestCoordinator {
  final Map<String, Future<Object?>> _inFlight = {};

  /// Runs [task] for [key], or joins the one already running for it.
  Future<T> run<T>(String key, Future<T> Function() task) {
    final existing = _inFlight[key];
    if (existing != null) return existing.then((v) => v as T);

    final future = task();
    _inFlight[key] = future;
    // Free the key once the task settles. This is a separate listener that
    // ignores the outcome, so it neither swallows nor duplicates the
    // result/error that callers awaiting `future` itself receive (and it does
    // not surface as an unhandled async error on failure).
    unawaited(
      future.then((_) {}, onError: (_, _) {}).whenComplete(() {
        if (identical(_inFlight[key], future)) _inFlight.remove(key);
      }),
    );
    return future;
  }

  /// Whether a request for [key] is currently running.
  bool isRunning(String key) => _inFlight.containsKey(key);
}
