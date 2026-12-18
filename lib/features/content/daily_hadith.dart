import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

/// The id chosen for a day (`yyyyMMdd`), or null when nothing is published.
/// Throws when the server cannot be reached.
typedef DailyFetch = Future<String?> Function(String day);

/// Reads `daily_content/{day}`, one document.
DailyFetch firestoreDailyFetch(FirebaseFirestore db) => (day) async {
  final doc = await db
      .collection('daily_content')
      .doc(day)
      .get(const GetOptions(source: Source.server));
  final id = doc.data()?['hadithId'];
  return id is String ? id : null;
};

/// Today's hadith: the one published for the date, otherwise one of the cached
/// hadiths in turn, so it works offline.
class DailyHadith {
  DailyHadith(
    this._box,
    this._hadiths, {
    this.fetch,
    this.showPending = false,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _key = 'daily_hadith';

  /// How long to wait before asking again when a day had nothing published.
  static const _retryAfter = Duration(hours: 6);

  final Box<dynamic> _box;
  final SyncedHadiths _hadiths;

  /// Null when Firebase could not start.
  final DailyFetch? fetch;
  final bool showPending;
  final DateTime Function() _now;

  /// Null until there is a cached hadith that may be shown.
  final current = Rxn<ContentItem>();

  static String dayKey(DateTime d) =>
      '${d.year}${'${d.month}'.padLeft(2, '0')}${'${d.day}'.padLeft(2, '0')}';

  /// Shows what is cached, then asks the server if needed. Never throws.
  Future<void> load() async {
    _show();
    try {
      await _fetchToday();
      _show();
      await _hadiths.refresh();
      _show();
    } catch (e) {
      AppLog.error('daily_hadith', e);
    }
  }

  /// The stored choice, when it was made for today.
  Map<dynamic, dynamic>? get _today {
    final saved = _box.get(_key);
    return saved is Map && saved['day'] == dayKey(_now()) ? saved : null;
  }

  Future<void> _fetchToday() async {
    final ask = fetch;
    if (ask == null) return;
    final saved = _today;
    if (saved != null) {
      if (saved['id'] != null) return;
      final checked = DateTime.fromMillisecondsSinceEpoch(
        saved['checkedAt'] as int,
      );
      if (_now().difference(checked) < _retryAfter) return;
    }
    final day = dayKey(_now());
    try {
      final id = await ask(day);
      await _box.put(_key, {
        'day': day,
        'id': id,
        'checkedAt': _now().millisecondsSinceEpoch,
      });
    } catch (e) {
      // Offline: nothing is recorded, so the next visit asks again.
      AppLog.error('daily_hadith_fetch', e);
    }
  }

  void _show() {
    final items = _hadiths.read(showPending: showPending).items;
    if (items.isEmpty) {
      current.value = null;
      return;
    }
    final chosen = items.firstWhereOrNull((i) => i.id == _today?['id']);
    final now = _now();
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(2026)).inDays;
    current.value = chosen ?? items[days % items.length];
  }
}
