import 'dart:convert';

import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:hive/hive.dart';

/// Synced documents in `cacheBox`, one key per document:
/// `content:<module>:<id>`. This is what screens read.
class ContentCache {
  ContentCache(this._box);

  final Box<dynamic> _box;

  static String _prefix(String module) => 'content:$module:';

  Map<String, Map<String, dynamic>> readAll(String module) {
    final prefix = _prefix(module);
    return {
      for (final key in _box.keys)
        if (key is String && key.startsWith(prefix))
          if (_box.get(key) case final Map value)
            key.substring(prefix.length): Map<String, dynamic>.from(value),
    };
  }

  /// Modules that have at least one cached document.
  Set<String> modules() => {
    for (final key in _box.keys)
      if (key is String && key.startsWith('content:')) key.split(':')[1],
  };

  /// Approximate size of a module's documents, as UTF-8 JSON.
  int sizeOf(String module) => readAll(
    module,
  ).values.fold(0, (sum, doc) => sum + utf8.encode(jsonEncode(doc)).length);

  Future<void> clear(String module) {
    final prefix = _prefix(module);
    return _box.deleteAll([
      for (final key in _box.keys)
        if (key is String && key.startsWith(prefix)) key,
    ]);
  }

  /// Upserts changed documents and drops tombstoned ones. Safe to repeat.
  /// With [replace] (a full download), documents not in [records] are dropped.
  Future<void> apply(
    String module,
    Iterable<RemoteRecord> records, {
    bool replace = false,
  }) async {
    final prefix = _prefix(module);
    final upserts = <String, dynamic>{};
    final removals = <String>{
      if (replace)
        for (final id in readAll(module).keys) '$prefix$id',
    };
    // Records arrive oldest first, so the last change to a document wins.
    for (final r in records) {
      final key = '$prefix${r.id}';
      if (r.removed) {
        upserts.remove(key);
        removals.add(key);
      } else {
        removals.remove(key);
        upserts[key] = r.data;
      }
    }
    if (upserts.isNotEmpty) await _box.putAll(upserts);
    if (removals.isNotEmpty) await _box.deleteAll(removals);
  }
}
