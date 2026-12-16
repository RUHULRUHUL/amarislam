import 'package:amarislam/features/tasbih/tasbih_store.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// The digital tasbih. State lives in [TasbihStore] (Hive), so an unfinished
/// session is restored after the app is closed.
class TasbihController extends GetxController {
  TasbihController(this._store, {this.haptics = true});

  final TasbihStore _store;

  /// Off in tests, where the platform channel is not available.
  final bool haptics;

  final count = 0.obs;
  final laps = 0.obs;
  final target = 33.obs;
  final zikirId = RxnString();
  final dailyGoal = 0.obs;
  final todayLaps = 0.obs;

  @override
  void onInit() {
    super.onInit();
    count.value = _store.count;
    laps.value = _store.laps;
    target.value = _store.target;
    zikirId.value = _store.zikirId;
    dailyGoal.value = _store.dailyGoal;
    todayLaps.value = _store.todayLaps;
  }

  void increment() {
    count.value++;
    _tap();
    if (count.value >= target.value) {
      count.value = 0;
      laps.value++;
      _store.addLapToHistory();
      todayLaps.value = _store.todayLaps;
      if (haptics) HapticFeedback.heavyImpact();
    }
    _store.saveSession(count.value, laps.value);
  }

  /// Steps back one bead, crossing a completed lap if need be.
  void undo() {
    if (count.value == 0 && laps.value == 0) return;
    if (count.value == 0) {
      laps.value--;
      count.value = target.value - 1;
      _store.removeLapFromHistory();
      todayLaps.value = _store.todayLaps;
    } else {
      count.value--;
    }
    _tap();
    _store.saveSession(count.value, laps.value);
  }

  void reset() {
    count.value = 0;
    laps.value = 0;
    _store.saveSession(0, 0);
    if (haptics) HapticFeedback.vibrate();
  }

  void setTarget(int value) {
    target.value = value.clamp(1, TasbihStore.maxTarget);
    count.value = 0;
    _store.setTarget(target.value);
    _store.saveSession(0, laps.value);
  }

  void setZikir(String? id) {
    zikirId.value = id;
    _store.setZikir(id);
  }

  void setDailyGoal(int value) {
    dailyGoal.value = value.clamp(0, TasbihStore.maxTarget);
    _store.setDailyGoal(dailyGoal.value);
  }

  void _tap() {
    if (haptics) HapticFeedback.mediumImpact();
  }
}
