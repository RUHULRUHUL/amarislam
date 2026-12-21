import 'package:amarislam/features/prayer/prayer_schedule.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

/// What the user chose for prayer reminders, kept in the settings box. Off
/// until the user turns it on, so nothing is shown without a clear choice.
class ReminderSettings {
  ReminderSettings(this._box)
    : enabled = (_box.get(_enabledKey) == true).obs,
      prayers = _readPrayers(_box).obs,
      minutesBefore = _readOffset(_box).obs,
      exact = (_box.get(_exactKey) == true).obs;

  static const _enabledKey = 'reminderEnabled';
  static const _prayersKey = 'reminderPrayers';
  static const _offsetKey = 'reminderMinutesBefore';
  static const _exactKey = 'reminderExact';

  /// Offered choices, in minutes before the prayer time.
  static const offsets = [0, 5, 10, 15, 30];

  final Box<dynamic> _box;
  final RxBool enabled;
  final RxSet<String> prayers;
  final RxInt minutesBefore;

  /// The user asked for exact timing. It only applies while the system also
  /// allows exact alarms.
  final RxBool exact;

  static Set<String> _readPrayers(Box<dynamic> box) {
    final stored = box.get(_prayersKey);
    if (stored is! List) return {...prayerKeys};
    return {
      for (final key in stored)
        if (prayerKeys.contains(key)) key as String,
    };
  }

  static int _readOffset(Box<dynamic> box) {
    final stored = box.get(_offsetKey);
    return stored is int && offsets.contains(stored) ? stored : 0;
  }

  Future<void> setEnabled(bool value) async {
    enabled.value = value;
    await _box.put(_enabledKey, value);
  }

  Future<void> setPrayer(String key, bool on) async {
    if (on) {
      prayers.add(key);
    } else {
      prayers.remove(key);
    }
    await _box.put(_prayersKey, prayers.toList());
  }

  Future<void> setExact(bool value) async {
    exact.value = value;
    await _box.put(_exactKey, value);
  }

  Future<void> setMinutesBefore(int minutes) async {
    minutesBefore.value = minutes;
    await _box.put(_offsetKey, minutes);
  }
}
