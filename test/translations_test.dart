import 'dart:io';

import 'package:amarislam/localization/ar.dart';
import 'package:amarislam/localization/bn.dart';
import 'package:amarislam/localization/en.dart';
import 'package:flutter_test/flutter_test.dart';

Set<String> _params(String text) =>
    RegExp('@[a-z]+').allMatches(text).map((m) => m[0]!).toSet();

void main() {
  for (final (name, map) in [('bn', bn), ('ar', ar)]) {
    test('$name has the same keys and placeholders as en', () {
      expect(map.keys.toSet(), en.keys.toSet());
      for (final key in en.keys) {
        expect(map[key]!.trim(), isNotEmpty, reason: key);
        expect(_params(map[key]!), _params(en[key]!), reason: key);
      }
    });
  }

  test('every key used in the code exists', () {
    final used = RegExp(r"'([a-z0-9_]+)'\s*\.tr(?:Params)?\b");
    final missing = <String>{
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final m in used.allMatches(file.readAsStringSync()))
            if (!en.containsKey(m[1])) m[1]!,
    };
    expect(missing, isEmpty);
  });
}
