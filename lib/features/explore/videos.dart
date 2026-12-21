import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/quran/quran_search.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

/// A YouTube video. Only its details are stored; YouTube plays it.
class Video {
  Video.fromJson(this.id, Map<String, dynamic> json)
    : youtubeId = json['youtubeId'] as String,
      title = _text(json['title']),
      description = _text(json['description']),
      channel = json['channel'] as String? ?? '',
      category = json['category'] as String,
      categoryTitle = _text(json['categoryTitle']),
      language = json['language'] as String? ?? '',
      series = json['series'] as String?,
      seriesTitle = _text(json['seriesTitle']),
      order = json['order'] as int? ?? 0,
      approved = json['reviewStatus'] == 'approved' {
    if (!_youtubeId.hasMatch(youtubeId) || title.isEmpty) {
      throw const FormatException('bad video');
    }
  }

  static final _youtubeId = RegExp(r'^[\w-]{11}$');

  static Localized _text(Object? json) =>
      json == null ? const {} : (json as Map).cast<String, String>();

  final String id;
  final String youtubeId;
  final Localized title;
  final Localized description;
  final String channel;
  final String category;
  final Localized categoryTitle;

  /// The spoken language, as a code such as `bn`.
  final String language;

  /// Videos with the same series belong together, in [order].
  final String? series;
  final Localized seriesTitle;
  final int order;
  final bool approved;

  Uri get url => Uri.https('www.youtube.com', '/watch', {'v': youtubeId});

  late final String _searchText = normalizeText(
    [...title.values, ...description.values, channel].join(' '),
  );

  bool matches(String query) => _searchText.contains(normalizeText(query));
}

/// Videos synced from the `videos` collection, in the editors' order.
class VideoRepository {
  VideoRepository(this._cache, this._engine, {this.showPending = false});

  static const module = 'videos';

  final ContentCache _cache;

  /// Null when Firebase could not start; the cache still works.
  final SyncEngine? _engine;
  final bool showPending;

  List<Video> read() {
    final out = <Video>[];
    for (final e in _cache.readAll(module).entries) {
      try {
        final video = Video.fromJson(e.key, e.value);
        if (showPending || video.approved) out.add(video);
      } catch (error) {
        // One broken document must not hide the rest.
        AppLog.error('videos', error);
      }
    }
    return out..sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    });
  }

  Future<SyncOutcome?> refresh({bool force = false}) async =>
      _engine?.sync(module, force: force);
}

/// The other videos of the same series.
List<Video> seriesOf(Video video, List<Video> all) => [
  if (video.series != null)
    for (final v in all)
      if (v.series == video.series && v.id != video.id) v,
];

/// Others in the same category, without those already listed as the series.
List<Video> relatedTo(Video video, List<Video> all, {int limit = 6}) => [
  for (final v in all)
    if (v.id != video.id &&
        v.category == video.category &&
        (video.series == null || v.series != video.series))
      v,
].take(limit).toList();

/// Saved videos and how far each was watched, kept on the phone.
class VideoProgress {
  VideoProgress(this._box, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      saved = {
        ...(_box.get(_savedKey, defaultValue: const []) as List).cast<String>(),
      }.obs,
      _watched = {
        for (final e
            in (_box.get(_watchedKey, defaultValue: const {}) as Map).entries)
          e.key as String: Map<String, dynamic>.from(e.value as Map),
      }.obs;

  static const _savedKey = 'video_saved';
  static const _watchedKey = 'video_watched';
  static const _keep = 200;

  /// Less than this many seconds is not worth continuing.
  static const _started = 10;

  final Box<dynamic> _box;
  final DateTime Function() _now;
  final RxSet<String> saved;
  final RxMap<String, Map<String, dynamic>> _watched;

  Future<void> toggleSaved(String id) async {
    if (!saved.remove(id)) saved.add(id);
    await _box.put(_savedKey, saved.toList());
  }

  /// Seconds to start from: 0 for a new or finished video.
  int positionOf(String id) => _watched[id]?['position'] as int? ?? 0;

  /// Watched video ids, newest first.
  List<String> get history {
    final ids = _watched.keys.toList();
    int at(String id) => _watched[id]!['at'] as int;
    return ids..sort((a, b) => at(b).compareTo(at(a)));
  }

  List<String> get unfinished => [
    for (final id in history)
      if (positionOf(id) > 0) id,
  ];

  /// [duration] is 0 while unknown. The last 5 percent count as finished.
  Future<void> record(String id, int position, {int duration = 0}) async {
    final finished = duration > 0 && position >= duration * 0.95;
    _watched[id] = {
      'at': _now().millisecondsSinceEpoch,
      'position': finished || position < _started ? 0 : position,
    };
    for (final old in history.skip(_keep).toList()) {
      _watched.remove(old);
    }
    await _box.put(_watchedKey, Map<String, dynamic>.of(_watched));
  }

  Future<void> clearHistory() async {
    _watched.clear();
    await _box.delete(_watchedKey);
  }
}
