import 'package:amarislam/features/tasbih/tasbih_controller.dart';
import 'package:amarislam/features/tasbih/tasbih_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var n = 0;
  Future<TasbihStore> newStore() async =>
      TasbihStore(await Hive.openBox('tasbih_t${n++}', bytes: Uint8List(0)));

  TasbihController make(TasbihStore store) =>
      TasbihController(store, haptics: false)..onInit();

  test('counting rolls over into a lap at the target', () async {
    final c = make(await newStore());
    c.setTarget(3);
    c.increment();
    c.increment();
    expect(c.count.value, 2);
    expect(c.laps.value, 0);
    c.increment();
    expect(c.count.value, 0);
    expect(c.laps.value, 1);
    expect(c.todayLaps.value, 1);
  });

  test('undo steps back, crossing a lap boundary', () async {
    final c = make(await newStore());
    c.setTarget(3);
    c.increment();
    c.increment();
    c.increment(); // lap 1, count 0
    expect(c.laps.value, 1);
    c.undo(); // back into the finished lap
    expect(c.laps.value, 0);
    expect(c.count.value, 2);
    expect(c.todayLaps.value, 0);
    c.undo();
    expect(c.count.value, 1);
  });

  test('undo at zero does nothing', () async {
    final c = make(await newStore());
    c.undo();
    expect(c.count.value, 0);
    expect(c.laps.value, 0);
  });

  test('a custom target is clamped and persisted', () async {
    final store = await newStore();
    make(store).setTarget(99999);
    expect(store.target, TasbihStore.maxTarget);
    make(store).setTarget(500);
    expect(make(store).target.value, 500);
  });

  test('an unfinished session is restored after a restart', () async {
    final store = await newStore();
    final c = make(store);
    c.setTarget(33);
    c.increment();
    c.increment();
    expect(c.count.value, 2);
    // A fresh controller on the same box.
    final restored = make(store);
    expect(restored.count.value, 2);
    expect(restored.target.value, 33);
  });

  test('reset clears the session but keeps history', () async {
    final c = make(await newStore());
    c.setTarget(1);
    c.increment(); // lap 1
    c.increment(); // lap 2
    expect(c.todayLaps.value, 2);
    c.reset();
    expect(c.count.value, 0);
    expect(c.laps.value, 0);
    expect(c.todayLaps.value, 2);
  });

  test('a daily goal is kept', () async {
    final store = await newStore();
    make(store).setDailyGoal(5);
    expect(make(store).dailyGoal.value, 5);
  });

  test('choosing and clearing a zikir phrase', () async {
    final store = await newStore();
    final c = make(store);
    c.setZikir('zikir-subhanallah');
    expect(make(store).zikirId.value, 'zikir-subhanallah');
    c.setZikir(null);
    expect(make(store).zikirId.value, isNull);
  });
}
