// Validates every content file. CI runs this with the other tests.
import 'dart:convert';
import 'dart:io';

import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/prayer_pose.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _read(String path) =>
    json.decode(File(path).readAsStringSync()) as Map<String, dynamic>;

List<Map<String, dynamic>> _items(Map<String, dynamic> module) =>
    (module['items'] as List).cast<Map<String, dynamic>>();

bool _filled(Object? value) => value is String && value.trim().isNotEmpty;

void main() {
  final surahs =
      json.decode(File('assets/json/surahs.json').readAsStringSync()) as List;

  for (final name in ContentRepository.modules) {
    group(name, () {
      final module = _read('content/$name.json');
      final items = _items(module);
      final categories = {
        for (final c in module['categories'] as List) c['id'] as String,
      };
      final sources = module['sources'] as Map<String, dynamic>;

      test('has the module header', () {
        expect(module['module'], name);
        expect(module['schema'], 1);
        for (final source in sources.values) {
          expect(_filled(source['name']), isTrue);
          expect(_filled(source['license']), isTrue);
          expect(source['url'], startsWith('https://'));
        }
        for (final category in module['categories'] as List) {
          for (final language in ['en', 'bn', 'ar']) {
            expect(_filled(category['title'][language]), isTrue);
          }
        }
      });

      test('every item is complete', () {
        final ids = <String>{};
        for (final item in items) {
          final id = item['id'] as String;
          expect(ids.add(id), isTrue, reason: 'repeated id $id');
          expect(categories, contains(item['category']), reason: id);
          expect(sources, contains(item['source']), reason: id);
          for (final language in ['en', 'bn', 'ar']) {
            expect(_filled(item['title'][language]), isTrue, reason: id);
          }
          if (item['quran'] case final Map<String, dynamic> range) {
            final surah = surahs[(range['surah'] as int) - 1];
            expect(range['from'], greaterThanOrEqualTo(1), reason: id);
            expect(range['to'], greaterThanOrEqualTo(range['from']));
            expect(range['to'], lessThanOrEqualTo(surah['numberOfAyahs']));
          } else {
            // Guide steps are instructions; not every one has a recitation.
            if (item['source'] != 'guide') {
              expect(_filled(item['arabic']), isTrue, reason: id);
            }
            final text = item['text'] as Map<String, dynamic>;
            expect(text, isNotEmpty, reason: id);
            expect(text.values.every(_filled), isTrue, reason: id);
          }
          if (item['source'] == 'hadeethenc') {
            expect(_filled(item['grade']['en']), isTrue, reason: id);
          }
        }
      });

      test('every item has a reference', () {
        for (final item in items) {
          final references = item['references'] as List;
          expect(references, isNotEmpty, reason: item['id'] as String);
          for (final reference in references) {
            expect(reference['url'], startsWith('https://'));
            expect(_filled(reference['label']['en']), isTrue);
          }
        }
      });

      test('review fields are valid; approval names a reviewer', () {
        for (final item in items) {
          final id = item['id'] as String;
          expect(
            item['reviewStatus'],
            isIn(['pending', 'approved', 'rejected']),
            reason: id,
          );
          expect(item['contentVersion'], greaterThanOrEqualTo(1), reason: id);
          if (item['reviewStatus'] == 'approved') {
            expect(_filled(item['reviewer']), isTrue, reason: id);
          }
        }
      });

      test('the release file holds exactly the approved items', () {
        expect(
          _items(_read('assets/content/$name.json')),
          items.where((i) => i['reviewStatus'] == 'approved').toList(),
          reason: 'run: python tool/build_content.py --publish .',
        );
      });
    });
  }

  test('daily quotes are short enough for the Home card', () {
    for (final item in _items(_read('content/quotes.json'))) {
      final text = (item['text'] as Map)['en'] as String;
      expect(text.length, lessThanOrEqualTo(330), reason: '${item['id']}');
    }
  });

  test('every prayer position in the guide can be drawn', () {
    for (final item in _items(_read('content/salah.json'))) {
      if (item['pose'] != null) {
        expect(PrayerPose.names, contains(item['pose']));
      }
    }
  });

  test('the lists are whole', () {
    expect(_items(_read('content/names.json')), hasLength(99));
    expect(_items(_read('content/kalimas.json')), hasLength(6));
  });

  test('content stays inside its size budget', () {
    for (final name in ContentRepository.modules) {
      expect(File('content/$name.json').lengthSync(), lessThan(600 * 1024));
    }
  });

  test('a release build drops anything not approved', () async {
    final repository = ContentRepository(
      showPending: false,
      // Even if a draft file were read, its pending items are filtered out.
      load: (path) async {
        expect(path, startsWith('assets/content/'));
        final data =
            jsonDecode(File('content/kalimas.json').readAsStringSync())
                as Map<String, dynamic>;
        (data['items'] as List).first['reviewStatus'] = 'pending';
        return jsonEncode(data);
      },
    );
    expect((await repository.module('kalimas')).items, hasLength(5));
  });

  test('search ignores Arabic vowel marks', () async {
    final repository = ContentRepository(
      showPending: true,
      load: (path) async => File(path).readAsStringSync(),
    );
    final kalima = (await repository.module('kalimas')).items.first;
    expect(kalima.matches('لا اله الا الله'), isTrue);
    expect(kalima.matches('messenger'), isTrue);
    expect(kalima.matches('zzz'), isFalse);
  });
}
