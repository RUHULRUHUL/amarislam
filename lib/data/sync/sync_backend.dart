/// One changed document in a module's delta.
///
/// [removed] is a tombstone: the document was unpublished or deleted and must
/// leave the local cache. [data] holds only Hive-storable primitives, lists and
/// maps (the backend converts server timestamps).
class RemoteRecord {
  const RemoteRecord(this.id, this.data) : removed = false;
  const RemoteRecord.removed(this.id) : data = const {}, removed = true;

  final String id;
  final Map<String, dynamic> data;
  final bool removed;
}

/// A page of changes, ordered by (updatedAt, document id).
///
/// [cursor] points just after the last record of this page and is opaque to the
/// engine. It is null only when [records] is empty.
class DeltaPage {
  const DeltaPage({
    required this.records,
    required this.cursor,
    required this.hasMore,
  });

  final List<RemoteRecord> records;
  final String? cursor;
  final bool hasMore;
}

/// The server side of sync. The Firestore implementation is wired in once there
/// is dynamic content (Phase 9); tests use a fake.
abstract interface class SyncBackend {
  /// The module's version from `app_meta/content_versions`. One document read.
  Future<int> fetchVersion(String module);

  /// Changes after [cursor] (everything when null), at most [limit] records.
  Future<DeltaPage> fetchDelta(
    String module, {
    required String? cursor,
    required int limit,
  });
}
