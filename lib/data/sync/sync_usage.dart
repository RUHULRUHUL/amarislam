import 'package:hive/hive.dart';

/// Running totals for one module, to compare with the Firebase usage page.
/// [bytes] is approximate (UTF-8 JSON of the documents received).
class SyncUsage {
  const SyncUsage({this.reads = 0, this.writes = 0, this.bytes = 0});

  final int reads;
  final int writes;
  final int bytes;
}

/// Usage counters in `syncMetaBox` under `usage:<module>`. Clearing the content
/// cache keeps them.
class SyncUsageStore {
  SyncUsageStore(this._box);

  final Box<dynamic> _box;

  SyncUsage read(String module) {
    final raw = _box.get('usage:$module');
    if (raw is! Map) return const SyncUsage();
    int at(String key) => raw[key] is int ? raw[key] as int : 0;
    return SyncUsage(
      reads: at('reads'),
      writes: at('writes'),
      bytes: at('bytes'),
    );
  }

  Future<void> add(
    String module, {
    int reads = 0,
    int writes = 0,
    int bytes = 0,
  }) {
    final u = read(module);
    return _box.put('usage:$module', {
      'reads': u.reads + reads,
      'writes': u.writes + writes,
      'bytes': u.bytes + bytes,
    });
  }
}
