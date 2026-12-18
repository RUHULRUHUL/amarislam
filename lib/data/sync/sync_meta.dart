/// Per-module local sync state, kept in `syncMetaBox`.
///
/// Hive is the single source of truth (Phase 8). [version] is the module
/// version of the cache we hold — advanced only after a delta sync fully
/// succeeds, so a half-finished sync never moves it. 0 means "never synced".
///
/// [nextCheckAt] gates version checks (TTL): the engine checks the remote
/// version only once this time has passed. [deltaCursor] is the position of the
/// newest record applied by the last successful sync; the next delta starts
/// after it. [failureCount] counts consecutive failed syncs, for backoff.
class SyncMeta {
  const SyncMeta({
    this.version = 0,
    this.lastSyncAt,
    this.nextCheckAt,
    this.deltaCursor,
    this.failureCount = 0,
  });

  final int version;
  final DateTime? lastSyncAt;
  final DateTime? nextCheckAt;
  final String? deltaCursor;
  final int failureCount;

  static const empty = SyncMeta();

  bool get neverSynced => version == 0 && lastSyncAt == null;

  /// True when a version check is allowed now (no gate, or the gate has passed).
  bool isCheckDue(DateTime now) =>
      nextCheckAt == null || !now.isBefore(nextCheckAt!);

  SyncMeta copyWith({
    int? version,
    DateTime? lastSyncAt,
    DateTime? nextCheckAt,
    String? deltaCursor,
    bool clearDeltaCursor = false,
    int? failureCount,
  }) {
    return SyncMeta(
      version: version ?? this.version,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      nextCheckAt: nextCheckAt ?? this.nextCheckAt,
      deltaCursor: clearDeltaCursor ? null : (deltaCursor ?? this.deltaCursor),
      failureCount: failureCount ?? this.failureCount,
    );
  }

  /// Serialised as a plain map of primitives (epoch millis for times) so Hive
  /// stores it without a custom adapter.
  Map<String, dynamic> toMap() => {
    'version': version,
    'lastSyncAt': lastSyncAt?.millisecondsSinceEpoch,
    'nextCheckAt': nextCheckAt?.millisecondsSinceEpoch,
    'deltaCursor': deltaCursor,
    'failureCount': failureCount,
  };

  factory SyncMeta.fromMap(Map<dynamic, dynamic> map) {
    DateTime? at(Object? v) =>
        v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;
    return SyncMeta(
      version: map['version'] is int ? map['version'] as int : 0,
      lastSyncAt: at(map['lastSyncAt']),
      nextCheckAt: at(map['nextCheckAt']),
      deltaCursor: map['deltaCursor'] is String
          ? map['deltaCursor'] as String
          : null,
      failureCount: map['failureCount'] is int ? map['failureCount'] as int : 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SyncMeta &&
      other.version == version &&
      other.lastSyncAt == lastSyncAt &&
      other.nextCheckAt == nextCheckAt &&
      other.deltaCursor == deltaCursor &&
      other.failureCount == failureCount;

  @override
  int get hashCode =>
      Object.hash(version, lastSyncAt, nextCheckAt, deltaCursor, failureCount);

  @override
  String toString() =>
      'SyncMeta(v$version, last=$lastSyncAt, next=$nextCheckAt, cursor=$deltaCursor)';
}
