import 'package:amarislam/data/sync/delta_sync_backend.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// [SyncSource] on Firestore. A module is a collection of the same name.
///
/// Every read goes to the server: offline must fail rather than look like an
/// empty result, which would advance the local version with nothing fetched.
class FirestoreSyncSource implements SyncSource {
  FirestoreSyncSource(this._db);

  final FirebaseFirestore _db;

  static const _server = GetOptions(source: Source.server);

  @override
  Future<int> version(String module) async {
    final doc = await _db
        .collection('app_meta')
        .doc('content_versions')
        .get(_server);
    final v = doc.data()?[module];
    return v is int ? v : 0;
  }

  @override
  Future<List<SyncRow>> removals(
    String module, {
    required SyncPosition? after,
    required int limit,
  }) => _page(
    _db.collection('removals').where('module', isEqualTo: module),
    'removedAt',
    after,
    limit,
  );

  @override
  Future<List<SyncRow>> published(
    String module, {
    required SyncPosition? after,
    required int limit,
  }) => _page(
    _db.collection(module).where('status', isEqualTo: 'published'),
    'updatedAt',
    after,
    limit,
  );

  Future<List<SyncRow>> _page(
    Query<Map<String, dynamic>> query,
    String timeField,
    SyncPosition? after,
    int limit,
  ) async {
    var q = query.orderBy(timeField).orderBy(FieldPath.documentId);
    if (after != null) {
      q = q.startAfter([Timestamp(after.seconds, after.nanos), after.id]);
    }
    final snapshot = await q.limit(limit).get(_server);
    return [
      for (final doc in snapshot.docs)
        _row(doc.id, doc.data(), doc.data()[timeField]),
    ];
  }

  SyncRow _row(String id, Map<String, dynamic> data, Object? time) {
    if (time is! Timestamp) throw const FormatException('timestamp expected');
    return (
      at: (seconds: time.seconds, nanos: time.nanoseconds, id: id),
      data: {for (final e in data.entries) e.key: _plain(e.value)},
    );
  }

  /// Hive and JSON can hold these; timestamps become epoch milliseconds.
  static Object? _plain(Object? v) => switch (v) {
    Timestamp() => v.millisecondsSinceEpoch,
    Map() => {for (final e in v.entries) '${e.key}': _plain(e.value)},
    List() => [for (final item in v) _plain(item)],
    null || String() || num() || bool() => v,
    _ => throw const FormatException('unsupported field type'),
  };
}
