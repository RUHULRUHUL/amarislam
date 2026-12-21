import 'package:get/get.dart';
import 'package:hive/hive.dart';

/// The cards Home can show.
enum HomeCard {
  nextPrayer,
  schedule,
  continueReading,
  dailyHadith,
  continueWatching,
  upcomingDate,
  quickAccess,
}

/// Which Home cards are shown and in what order. Kept in the settings box;
/// cards added in a later version appear at the end, unknown names are ignored.
class HomeLayout {
  HomeLayout(this._box)
    : order = _readOrder(_box).obs,
      hidden = _readHidden(_box).obs;

  static const _orderKey = 'homeOrder';
  static const _hiddenKey = 'homeHidden';

  final Box<dynamic> _box;
  final RxList<HomeCard> order;
  final RxSet<HomeCard> hidden;

  static List<HomeCard> _names(Object? stored) => [
    if (stored is List)
      for (final name in stored)
        ...HomeCard.values.where((c) => c.name == name),
  ];

  static List<HomeCard> _readOrder(Box<dynamic> box) {
    final saved = _names(box.get(_orderKey)).toSet().toList();
    return [...saved, ...HomeCard.values.where((c) => !saved.contains(c))];
  }

  static Set<HomeCard> _readHidden(Box<dynamic> box) =>
      _names(box.get(_hiddenKey)).toSet();

  List<HomeCard> get visible => [
    for (final c in order)
      if (!hidden.contains(c)) c,
  ];

  Future<void> setVisible(HomeCard card, bool shown) async {
    if (shown) {
      hidden.remove(card);
    } else {
      hidden.add(card);
    }
    await _box.put(_hiddenKey, [for (final c in hidden) c.name]);
  }

  /// Moves the card at [from] to position [to], as `ReorderableListView` gives.
  Future<void> move(int from, int to) async {
    if (from < 0 || from >= order.length) return;
    final card = order.removeAt(from);
    order.insert((to > from ? to - 1 : to).clamp(0, order.length), card);
    await _box.put(_orderKey, [for (final c in order) c.name]);
  }

  Future<void> reset() async {
    order.assignAll(HomeCard.values);
    hidden.clear();
    await _box.delete(_orderKey);
    await _box.delete(_hiddenKey);
  }
}
