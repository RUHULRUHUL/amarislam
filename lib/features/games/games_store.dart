import 'package:hive/hive.dart';

/// Progress for the Arabic-letter game, kept on the phone in `progressBox`.
///
/// Each letter sits in a Leitner box from 0 (new) to [mastered]. A right
/// answer moves it up a box, a wrong answer down one; the quiz asks the
/// lowest boxes first, so weak letters come back sooner.
class GamesStore {
  GamesStore(this._box);

  static const mastered = 5;
  static const _boxPrefix = 'letter_box_';
  static const _points = 'games_points';
  static const _daily = 'games_daily';

  final Box<dynamic> _box;

  int boxOf(String letterId) {
    final v = _box.get('$_boxPrefix$letterId');
    return v is int ? v.clamp(0, mastered) : 0;
  }

  int get points {
    final v = _box.get(_points);
    return v is int ? v : 0;
  }

  /// How many letters have reached the top box.
  int masteredCount(Iterable<String> letterIds) =>
      letterIds.where((id) => boxOf(id) >= mastered).length;

  static String _today() {
    final d = DateTime.now();
    return '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
  }

  bool get dailyDoneToday => _box.get(_daily) == _today();
  Future<void> markDailyDone() => _box.put(_daily, _today());

  Future<void> record(String letterId, {required bool correct}) async {
    final next = correct
        ? (boxOf(letterId) + 1).clamp(0, mastered)
        : (boxOf(letterId) - 1).clamp(0, mastered);
    await _box.put('$_boxPrefix$letterId', next);
    if (correct) await _box.put(_points, points + 10);
  }

  Future<void> resetProgress(Iterable<String> letterIds) async {
    await _box.deleteAll([
      for (final id in letterIds) '$_boxPrefix$id',
      _points,
      _daily,
    ]);
  }
}
