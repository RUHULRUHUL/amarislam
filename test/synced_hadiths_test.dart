import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

Map<String, dynamic> doc(String category, {String review = 'pending'}) => {
  'category': category,
  'categoryTitle': <dynamic, dynamic>{'en': category},
  'source': 'hadeethenc',
  'title': <dynamic, dynamic>{'en': 't'},
  'arabic': 'ا',
  'text': <dynamic, dynamic>{'en': 'x'},
  'grade': <dynamic, dynamic>{'en': 'Sahih'},
  'references': [
    <dynamic, dynamic>{
      'label': <dynamic, dynamic>{'en': 'l'},
      'url': 'https://example.com',
    },
  ],
  'reviewStatus': review,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cached documents become a module, skipping broken ones', () async {
    final cache = ContentCache(
      await Hive.openBox('synced_t', bytes: Uint8List(0)),
    );
    await cache.apply(SyncedHadiths.module, [
      RemoteRecord('b', doc('speech', review: 'approved')),
      RemoteRecord('a', doc('parents')),
      const RemoteRecord('broken', {'category': 'x'}),
    ]);
    final hadiths = SyncedHadiths(cache, null);

    final all = hadiths.read(showPending: true);
    expect(all.items.map((i) => i.id), ['a', 'b']);
    expect(all.categories.map((c) => c.id), ['parents', 'speech']);
    expect(all.items.first.references.single.url, 'https://example.com');

    // Release builds show reviewed items only.
    expect(hadiths.read(showPending: false).items.map((i) => i.id), ['b']);
    expect(await hadiths.refresh(), isNull);
  });
}
