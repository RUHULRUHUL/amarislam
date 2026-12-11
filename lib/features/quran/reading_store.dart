import 'package:amarislam/features/quran/models/bookmark_model.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

/// Last read position, bookmarks, favourite surahs, progress and the daily
/// reading goal. All on the device.
class ReadingStore extends GetxService {
  ReadingStore({
    required Box<dynamic> progress,
    required Box<dynamic> misc,
    required Box<Bookmark> bookmarks,
    DateTime Function()? clock,
  }) : _progress = progress,
       _misc = misc,
       _bookmarks = bookmarks,
       _clock = clock ?? DateTime.now;

  final Box<dynamic> _progress;
  final Box<dynamic> _misc;
  final Box<Bookmark> _bookmarks;
  final DateTime Function() _clock;

  /// Read this inside `Obx` to rebuild when anything here changes.
  final revision = 0.obs;

  void _changed() => revision.value++;

  // Last read. Same keys as before, so existing positions survive.
  (int, int)? get lastRead {
    final surah = _misc.get('lastReadSurah');
    final ayah = _misc.get('lastReadAyah');
    return surah is int ? (surah, ayah is int ? ayah : 1) : null;
  }

  Future<void> saveLastRead(int surah, int ayah) async {
    if (lastRead == (surah, ayah)) return;
    final writes = Future.wait([
      _misc.put('lastReadSurah', surah),
      _misc.put('lastReadAyah', ayah),
    ]);
    _changed();
    await writes;
  }

  // Bookmarked verses.
  static String _key(int surah, int ayah) => '${surah}_$ayah';

  bool isBookmarked(int surah, int ayah) =>
      _bookmarks.containsKey(_key(surah, ayah));

  List<Bookmark> get bookmarks =>
      _bookmarks.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  Future<void> toggleBookmark(int surah, String surahName, int ayah) async {
    final key = _key(surah, ayah);
    final write = _bookmarks.containsKey(key)
        ? _bookmarks.delete(key)
        : _bookmarks.put(
            key,
            Bookmark(
              surahNumber: surah,
              surahName: surahName,
              ayahNumber: ayah,
              timestamp: _clock(),
            ),
          );
    _changed();
    await write;
  }

  // Favourite surahs.
  List<int> get favourites =>
      List<int>.from(_progress.get('favouriteSurahs') as List? ?? const [])
        ..sort();

  bool isFavourite(int surah) => favourites.contains(surah);

  Future<void> toggleFavourite(int surah) async {
    final all = favourites;
    all.contains(surah) ? all.remove(surah) : all.add(surah);
    final write = _progress.put('favouriteSurahs', all);
    _changed();
    await write;
  }

  // Furthest verse reached in each surah.
  int furthest(int surah) => _progress.get('furthest_$surah') as int? ?? 0;

  // Verses read today, and the goal (0 means no goal).
  String get _today => _clock().toIso8601String().substring(0, 10);

  Set<int> get _readSet => _progress.get('readDay') == _today
      ? Set<int>.from(_progress.get('readAyahs') as List? ?? const [])
      : <int>{};

  int get readToday => _readSet.length;

  int get dailyGoal => _progress.get('dailyGoal') as int? ?? 0;

  Future<void> setDailyGoal(int ayahs) async {
    final write = _progress.put('dailyGoal', ayahs);
    _changed();
    await write;
  }

  /// [globalNumbers] are positions in the whole Quran.
  Future<void> markRead(
    int surah,
    int lastAyah,
    Iterable<int> globalNumbers,
  ) async {
    final read = _readSet;
    final before = read.length;
    read.addAll(globalNumbers);
    final further = lastAyah > furthest(surah);
    if (read.length == before && !further) return;
    final writes = Future.wait([
      _progress.put('readDay', _today),
      _progress.put('readAyahs', read.toList()),
      if (further) _progress.put('furthest_$surah', lastAyah),
    ]);
    _changed();
    await writes;
  }
}
