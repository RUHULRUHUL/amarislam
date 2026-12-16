import 'package:hive/hive.dart';

/// Tasbih counter state and history, kept on the phone in `progressBox`.
class TasbihStore {
  TasbihStore(this._box);

  static const _count = 'tasbih_count';
  static const _laps = 'tasbih_lap';
  static const _target = 'tasbih_target';
  static const _zikir = 'tasbih_zikir';
  static const _goal = 'tasbih_goal';
  static const _history = 'tasbih_history';

  static const presets = [33, 99, 100];
  static const maxTarget = 10000;

  final Box<dynamic> _box;

  int get count => _int(_count, 0);
  int get laps => _int(_laps, 0);
  int get target {
    final t = _int(_target, 33);
    return t < 1 ? 33 : (t > maxTarget ? maxTarget : t);
  }

  /// The chosen phrase's content id, or null for a plain counter.
  String? get zikirId => _box.get(_zikir) as String?;

  /// Laps the user aims for each day; 0 means none set.
  int get dailyGoal => _int(_goal, 0);

  int _int(String key, int fallback) {
    final v = _box.get(key);
    return v is int ? v : fallback;
  }

  static String _today() {
    final d = DateTime.now();
    return '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
  }

  Map<String, int> get history {
    final v = _box.get(_history);
    return v is Map ? v.cast<String, int>() : const {};
  }

  int get todayLaps => history[_today()] ?? 0;

  Future<void> saveSession(int count, int laps) async {
    await _box.put(_count, count);
    await _box.put(_laps, laps);
  }

  /// Adds one finished lap to today's history.
  Future<void> addLapToHistory() async {
    final map = Map<String, int>.from(history);
    final key = _today();
    map[key] = (map[key] ?? 0) + 1;
    await _box.put(_history, map);
  }

  /// Removes one lap from today (for undo across a lap boundary).
  Future<void> removeLapFromHistory() async {
    final map = Map<String, int>.from(history);
    final key = _today();
    final v = (map[key] ?? 0) - 1;
    if (v > 0) {
      map[key] = v;
    } else {
      map.remove(key);
    }
    await _box.put(_history, map);
  }

  Future<void> setTarget(int value) => _box.put(_target, value);
  Future<void> setZikir(String? id) =>
      id == null ? _box.delete(_zikir) : _box.put(_zikir, id);
  Future<void> setDailyGoal(int laps) => _box.put(_goal, laps);
}
