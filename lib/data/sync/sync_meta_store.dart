import 'package:amarislam/data/sync/sync_meta.dart';
import 'package:hive/hive.dart';

/// Reads and writes per-module [SyncMeta] in `syncMetaBox`.
///
/// Keys are namespaced `sync_meta:<module>` so this box can hold other sync
/// bookkeeping later without collisions.
class SyncMetaStore {
  SyncMetaStore(this._box);

  final Box<dynamic> _box;

  static String keyFor(String module) => 'sync_meta:$module';

  /// The stored meta for [module], or [SyncMeta.empty] if none/corrupt.
  SyncMeta read(String module) {
    final raw = _box.get(keyFor(module));
    if (raw is Map) return SyncMeta.fromMap(raw);
    return SyncMeta.empty;
  }

  Future<void> write(String module, SyncMeta meta) =>
      _box.put(keyFor(module), meta.toMap());

  /// Forget a module's sync state (e.g. on clear-cache). Does not touch the
  /// cached content itself, which lives in `cacheBox`.
  Future<void> clear(String module) => _box.delete(keyFor(module));

  /// Modules with stored sync state.
  Set<String> modules() => {
    for (final key in _box.keys)
      if (key is String && key.startsWith('sync_meta:'))
        key.substring('sync_meta:'.length),
  };

  bool isCheckDue(String module, DateTime now) => read(module).isCheckDue(now);
}
