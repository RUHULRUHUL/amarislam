import 'package:hive/hive.dart';

enum FastStatus { none, fasted, missed }

class FastRecord {
  const FastRecord(this.date, this.status, this.note);

  final DateTime date;
  final FastStatus status;
  final String note;
}

/// The user's fasts and daily checklist, kept on the phone only.
class FastingStore {
  FastingStore(this._box);

  static const _fast = 'fast_';
  static const _check = 'check_';

  static const checklist = [
    'check_fard',
    'check_quran',
    'check_taraweeh',
    'check_charity',
    'check_dua',
  ];

  final Box<dynamic> _box;

  static String _day(DateTime d) =>
      '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

  FastRecord record(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    final stored = _box.get('$_fast${_day(date)}');
    if (stored is! Map) return FastRecord(date, FastStatus.none, '');
    return FastRecord(
      date,
      FastStatus.values.firstWhere(
        (s) => s.name == stored['status'],
        orElse: () => FastStatus.none,
      ),
      stored['note'] as String? ?? '',
    );
  }

  Future<void> save(DateTime day, FastStatus status, String note) {
    final key = '$_fast${_day(day)}';
    if (status == FastStatus.none && note.isEmpty) return _box.delete(key);
    return _box.put(key, {'status': status.name, 'note': note});
  }

  /// Every day with something recorded, newest first.
  List<FastRecord> get records => [
    for (final key in _box.keys.whereType<String>())
      if (key.startsWith(_fast)) record(DateTime.parse(key.substring(5))),
  ]..sort((a, b) => b.date.compareTo(a.date));

  Set<String> done(DateTime day) => {
    ...(_box.get('$_check${_day(day)}', defaultValue: const []) as List)
        .cast<String>(),
  };

  Future<void> toggle(DateTime day, String item) {
    final items = done(day);
    if (!items.remove(item)) items.add(item);
    return _box.put('$_check${_day(day)}', items.toList());
  }
}
