import 'dart:convert';

import 'package:amarislam/data/sync/sync_backend.dart';

/// Where a row sits in (server time, document id) order.
typedef SyncPosition = ({int seconds, int nanos, String id});

/// A row from the server with its position. [data] holds only primitives.
typedef SyncRow = ({SyncPosition at, Map<String, dynamic> data});

/// The three queries sync needs. Each list is ordered by position and starts
/// after [after].
abstract interface class SyncSource {
  Future<int> version(String module);

  /// Entries of the public removal list for [module].
  Future<List<SyncRow>> removals(
    String module, {
    required SyncPosition? after,
    required int limit,
  });

  /// Published documents of [module].
  Future<List<SyncRow>> published(
    String module, {
    required SyncPosition? after,
    required int limit,
  });
}

/// Turns the published documents and the removal list into one delta.
///
/// Removals are always applied before documents, so a document that was
/// unpublished and then published again stays in the cache.
class DeltaSyncBackend implements SyncBackend {
  DeltaSyncBackend(this.source);

  final SyncSource source;

  @override
  Future<int> fetchVersion(String module) => source.version(module);

  @override
  Future<DeltaPage> fetchDelta(
    String module, {
    required String? cursor,
    required int limit,
  }) async {
    final from = cursor == null
        ? const <String, dynamic>{}
        : jsonDecode(cursor);
    var removed = _decode(from['r']);
    var changed = _decode(from['c']);
    final records = <RemoteRecord>[];
    var hasMore = true;

    final removals = await source.removals(
      module,
      after: removed,
      limit: limit,
    );
    for (final row in removals) {
      records.add(RemoteRecord.removed(row.data['docId'] as String));
      removed = row.at;
    }

    final room = limit - removals.length;
    if (room > 0) {
      final docs = await source.published(module, after: changed, limit: room);
      for (final row in docs) {
        records.add(RemoteRecord(row.at.id, row.data));
        changed = row.at;
      }
      hasMore = docs.length == room;
    }

    return DeltaPage(
      records: records,
      cursor: records.isEmpty
          ? null
          : jsonEncode({'r': _encode(removed), 'c': _encode(changed)}),
      hasMore: hasMore,
    );
  }

  static List<Object>? _encode(SyncPosition? p) =>
      p == null ? null : [p.seconds, p.nanos, p.id];

  static SyncPosition? _decode(Object? v) => v is List
      ? (seconds: v[0] as int, nanos: v[1] as int, id: v[2] as String)
      : null;
}
