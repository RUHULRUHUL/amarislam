import 'dart:convert';

import 'package:amarislam/core/result.dart';
import 'package:amarislam/data/sync/backoff.dart';
import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/request_coordinator.dart';
import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:amarislam/data/sync/sync_meta.dart';
import 'package:amarislam/data/sync/sync_meta_store.dart';
import 'package:amarislam/data/sync/sync_usage.dart';

sealed class SyncOutcome {
  const SyncOutcome();
}

/// The check was not due: no request was made.
final class SyncNotDue extends SyncOutcome {
  const SyncNotDue();
}

/// The server version matches the cache: one read, no collection query.
final class SyncUnchanged extends SyncOutcome {
  const SyncUnchanged();
}

/// The delta was applied. [changed] counts upserts and removals.
final class SyncUpdated extends SyncOutcome {
  const SyncUpdated(this.changed);

  final int changed;
}

/// The cache was cleared while this sync ran, so its result was dropped.
final class SyncDiscarded extends SyncOutcome {
  const SyncDiscarded();
}

/// Nothing was advanced; a retry is scheduled with backoff.
final class SyncFailed extends SyncOutcome {
  const SyncFailed(this.failure);

  final Failure failure;
}

/// Cache-first incremental sync for one module at a time.
///
/// Screens render [ContentCache] straight away and call [sync] in the
/// background. The local version advances only after every page has arrived and
/// been stored, so a failed sync leaves the old cache and version in place.
class SyncEngine {
  SyncEngine({
    required this.backend,
    required this.meta,
    required this.cache,
    this.usage,
    this.maxCacheBytes = 20 * 1024 * 1024,
    BackoffPolicy? backoff,
    this.ttl = const Duration(hours: 6),
    this.pageSize = 25,
    DateTime Function()? now,
  }) : backoff = backoff ?? BackoffPolicy(),
       _now = now ?? DateTime.now;

  final SyncBackend backend;
  final SyncMetaStore meta;
  final ContentCache cache;
  final SyncUsageStore? usage;

  /// Above this, other modules are dropped, least recently synced first.
  final int maxCacheBytes;
  final BackoffPolicy backoff;
  final Duration ttl;
  final int pageSize;
  final DateTime Function() _now;
  final RequestCoordinator _coordinator = RequestCoordinator();

  // A clear or eviction changes a module's token, so a sync that started
  // before it cannot write its (now partial) result back.
  int _epoch = 0;
  final Map<String, int> _cleared = {};
  Future<void> _writes = Future.value();

  /// Brings [module] up to date if a check is due. [force] skips the wait, for
  /// a "retry" button. Never throws.
  Future<SyncOutcome> sync(String module, {bool force = false}) {
    if (!force && !_isDue(meta.read(module))) {
      return Future.value(const SyncNotDue());
    }
    final token = _token(module);
    return _coordinator.run('$module:$token', () => _sync(module, token));
  }

  /// Deletes synced content and its sync state. Bookmarks, progress and usage
  /// counters are kept. The next [sync] downloads everything again.
  Future<void> clearCache() {
    _epoch++;
    return _locked(() async {
      for (final module in {...meta.modules(), ...cache.modules()}) {
        await _drop(module);
      }
    });
  }

  int get cacheBytes =>
      cache.modules().fold(0, (sum, m) => sum + cache.sizeOf(m));

  (int, int) _token(String module) => (_epoch, _cleared[module] ?? 0);

  /// Runs cache and metadata writes one at a time.
  Future<T> _locked<T>(Future<T> Function() body) {
    final result = _writes.then((_) => body());
    _writes = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  // Meta goes first: if the app dies between the two, the module re-downloads.
  Future<void> _drop(String module) async {
    await meta.clear(module);
    await cache.clear(module);
  }

  Future<void> _trim(String keep) async {
    var total = cacheBytes;
    if (total <= maxCacheBytes) return;
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    DateTime synced(String m) => meta.read(m).lastSyncAt ?? epoch;
    final others = cache.modules().where((m) => m != keep).toList()
      ..sort((a, b) => synced(a).compareTo(synced(b)));
    for (final module in others) {
      if (total <= maxCacheBytes) return;
      total -= cache.sizeOf(module);
      _cleared[module] = (_cleared[module] ?? 0) + 1;
      await _drop(module);
    }
  }

  // Counting must never make a sync fail.
  Future<void> _count(String module, int reads, [int bytes = 0]) async {
    try {
      await usage?.add(module, reads: reads, bytes: bytes);
    } catch (_) {}
  }

  bool _isDue(SyncMeta m) {
    final now = _now();
    if (m.isCheckDue(now)) return true;
    // A gate further away than we ever set means the phone clock moved back.
    final longest = ttl > backoff.max ? ttl : backoff.max;
    return m.nextCheckAt!.difference(now) > longest;
  }

  Future<SyncOutcome> _sync(String module, (int, int) token) async {
    var before = SyncMeta.empty;
    try {
      before = meta.read(module);
      final version = await backend.fetchVersion(module);
      await _count(module, 1);

      if (version == before.version) {
        return await _locked(() async {
          if (token != _token(module)) return const SyncDiscarded();
          await meta.write(
            module,
            before.copyWith(nextCheckAt: _now().add(ttl), failureCount: 0),
          );
          return const SyncUnchanged();
        });
      }

      // Hold every page until the last one arrives.
      final records = <RemoteRecord>[];
      var cursor = before.deltaCursor;
      var hasMore = true;
      while (hasMore) {
        final page = await backend.fetchDelta(
          module,
          cursor: cursor,
          limit: pageSize,
        );
        hasMore = page.hasMore;
        // A query is billed at least one read, even when it returns nothing.
        await _count(
          module,
          page.records.isEmpty ? 1 : page.records.length,
          page.records.fold<int>(
            0,
            (sum, r) => sum + utf8.encode(jsonEncode(r.data)).length,
          ),
        );
        if (page.records.isEmpty && !hasMore) break;
        if (page.cursor == null || page.cursor == cursor) {
          throw const FormatException('delta cursor did not advance');
        }
        records.addAll(page.records);
        cursor = page.cursor;
      }

      return await _locked(() async {
        if (token != _token(module)) return const SyncDiscarded();
        await cache.apply(module, records, replace: before.deltaCursor == null);
        final now = _now();
        await meta.write(
          module,
          SyncMeta(
            version: version,
            lastSyncAt: now,
            nextCheckAt: now.add(ttl),
            deltaCursor: cursor,
          ),
        );
        try {
          await _trim(module);
        } catch (_) {
          // The sync itself is stored; trimming runs again next time.
        }
        return SyncUpdated(records.length);
      });
    } catch (e) {
      await _locked(() async {
        if (token == _token(module)) await _scheduleRetry(module, before);
      });
      return SyncFailed(Failure.from(e));
    }
  }

  Future<void> _scheduleRetry(String module, SyncMeta before) async {
    final failures = before.failureCount + 1;
    try {
      await meta.write(
        module,
        before.copyWith(
          failureCount: failures,
          nextCheckAt: _now().add(backoff.delayFor(failures)),
        ),
      );
    } catch (_) {
      // Storage itself is failing; the next call simply tries again.
    }
  }
}
