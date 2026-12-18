import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/features/content/content_repository.dart';

/// Hadiths published from Firestore, shown like a bundled content module.
///
/// The cache is read straight away; [refresh] brings it up to date.
class SyncedHadiths {
  SyncedHadiths(this._cache, this._engine);

  static const module = 'hadiths';

  static const _sources = {
    'hadeethenc': ContentSource(
      name: 'HadeethEnc.com',
      url: 'https://hadeethenc.com',
      license: 'Republished unchanged with source (HadeethEnc terms)',
    ),
  };

  final ContentCache _cache;

  /// Null when Firebase could not start; the cache still works.
  final SyncEngine? _engine;

  ContentModule read({required bool showPending}) {
    final items = <ContentItem>[];
    final categories = <String, ContentCategory>{};
    for (final entry in _cache.readAll(module).entries) {
      try {
        final item = ContentItem.fromJson({...entry.value, 'id': entry.key});
        // One broken document must not hide the rest.
        if (!_sources.containsKey(item.sourceId)) continue;
        if (!showPending && !item.approved) continue;
        items.add(item);
        categories[item.category] = ContentCategory(
          item.category,
          (entry.value['categoryTitle'] as Map).cast<String, String>(),
        );
      } catch (e) {
        AppLog.error('synced_hadiths', e);
      }
    }
    items.sort((a, b) {
      final byCategory = a.category.compareTo(b.category);
      return byCategory != 0 ? byCategory : a.id.compareTo(b.id);
    });
    return ContentModule(
      categories: categories.values.toList(),
      sources: _sources,
      items: items,
    );
  }

  Future<SyncOutcome?> refresh({bool force = false}) async =>
      _engine?.sync(module, force: force);
}
