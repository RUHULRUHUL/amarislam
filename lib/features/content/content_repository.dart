import 'dart:convert';

import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:amarislam/features/quran/quran_search.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

/// Text in several languages, keyed `en`, `bn`, `ar`.
typedef Localized = Map<String, String>;

/// The wanted language, else English, else whatever there is.
String pick(Localized text, String language) =>
    text[language] ?? text['en'] ?? text.values.firstOrNull ?? '';

Localized _localized(Object? json) =>
    json == null ? const {} : (json as Map).cast<String, String>();

class ContentReference {
  const ContentReference(this.label, this.url);

  final Localized label;
  final String url;
}

class ContentSource {
  const ContentSource({
    required this.name,
    required this.url,
    required this.license,
    this.retrieved,
  });

  final String name;
  final String url;
  final String license;
  final String? retrieved;
}

/// A run of verses. The text itself comes from the bundled Quran, so it is
/// never copied into a content file.
class QuranRange {
  const QuranRange(this.surah, this.from, this.to);

  final int surah;
  final int from;
  final int to;
}

class ContentItem {
  ContentItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      category = json['category'] as String,
      sourceId = json['source'] as String,
      title = _localized(json['title']),
      arabic = json['arabic'] as String?,
      text = _localized(json['text']),
      grade = _localized(json['grade']),
      quran = switch (json['quran']) {
        final Map<String, dynamic> q => QuranRange(
          q['surah'] as int,
          q['from'] as int,
          q['to'] as int,
        ),
        _ => null,
      },
      references = [
        for (final r in json['references'] as List)
          ContentReference(_localized(r['label']), r['url'] as String),
      ],
      note = _localized(json['note']),
      pose = json['pose'] as String?,
      approved = json['reviewStatus'] == 'approved';

  final String id;
  final String category;
  final String sourceId;
  final Localized title;
  final String? arabic;
  final Localized text;
  final Localized grade;
  final QuranRange? quran;
  final List<ContentReference> references;

  /// Where schools of law differ on this step.
  final Localized note;

  /// A prayer position to draw, for guide steps.
  final String? pose;
  final bool approved;

  late final String _searchText = normalizeText(
    [...title.values, ...text.values].join(' '),
  );
  late final String _searchArabic = normalizeArabic(
    [arabic ?? '', title['ar'] ?? ''].join(' '),
  );

  bool matches(String query) {
    final text = normalizeText(query);
    if (text.isEmpty) return true;
    final arabic = normalizeArabic(query);
    return _searchText.contains(text) ||
        arabic.isNotEmpty && _searchArabic.contains(arabic);
  }
}

class ContentCategory {
  const ContentCategory(this.id, this.title);

  final String id;
  final Localized title;
}

class ContentModule {
  const ContentModule({
    required this.categories,
    required this.sources,
    required this.items,
    this.method = const {},
  });

  /// The school of law a guide follows. Empty for collections.
  final Localized method;

  /// Guides are ordered steps that can be ticked off as learned.
  bool get isGuide => method.isNotEmpty;

  final List<ContentCategory> categories;
  final Map<String, ContentSource> sources;
  final List<ContentItem> items;
}

/// Bundled learning content, one file per module, read when first opened.
class ContentRepository {
  ContentRepository({
    Future<String> Function(String path)? load,
    bool? showPending,
    this.synced,
  }) : _load = load ?? rootBundle.loadString,
       showPending = showPending ?? _testBuild;

  static const modules = [
    'salah',
    'wudu',
    'ghusl',
    'hajj',
    'manners',
    'quotes',
    'zikir',
    'duas',
    'kalimas',
    'names',
    'ramadan',
  ];

  /// Dev and staging builds carry unreviewed drafts. Release (prod) builds do
  /// not even bundle them: see the `flavors` entry in pubspec.yaml.
  static const _testBuild = appFlavor == 'dev' || appFlavor == 'staging';

  final Future<String> Function(String path) _load;
  final bool showPending;

  /// The `hadiths` module, which comes from the server instead of the bundle.
  final SyncedHadiths? synced;
  final Map<String, ContentModule> _cache = {};

  Future<ContentModule> module(String id) async {
    // Not kept in memory: a sync can change it.
    if (id == SyncedHadiths.module) {
      return synced?.read(showPending: showPending) ??
          const ContentModule(categories: [], sources: {}, items: []);
    }
    final cached = _cache[id];
    if (cached != null) return cached;
    final path = showPending ? 'content/$id.json' : 'assets/content/$id.json';
    final data = json.decode(await _load(path)) as Map<String, dynamic>;
    final items = [
      for (final item in data['items'] as List)
        ContentItem.fromJson(item as Map<String, dynamic>),
    ].where((i) => showPending || i.approved).toList();
    return _cache[id] = ContentModule(
      method: _localized(data['method']),
      categories: [
        for (final c in data['categories'] as List)
          ContentCategory(c['id'] as String, _localized(c['title'])),
      ],
      sources: {
        for (final e in (data['sources'] as Map<String, dynamic>).entries)
          e.key: ContentSource(
            name: e.value['name'] as String,
            url: e.value['url'] as String,
            license: e.value['license'] as String,
            retrieved: e.value['retrieved'] as String?,
          ),
      },
      items: items,
    );
  }
}

/// Items the user saved, and guide steps they ticked off as learned.
class ContentFavourites {
  ContentFavourites(this._box)
    : ids = _read(_box, _savedKey),
      learned = _read(_box, _learnedKey);

  static const _savedKey = 'contentFavourites';
  static const _learnedKey = 'contentLearned';

  static RxSet<String> _read(Box<dynamic> box, String key) =>
      {...(box.get(key, defaultValue: const []) as List).cast<String>()}.obs;

  final Box<dynamic> _box;
  final RxSet<String> ids;
  final RxSet<String> learned;

  Future<void> toggle(String id) => _toggle(ids, _savedKey, id);

  Future<void> toggleLearned(String id) => _toggle(learned, _learnedKey, id);

  Future<void> _toggle(RxSet<String> set, String key, String id) async {
    if (!set.remove(id)) set.add(id);
    await _box.put(key, set.toList());
  }
}
