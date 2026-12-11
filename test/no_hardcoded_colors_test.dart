// Colours come from the theme. Raw values are allowed only in lib/theme/.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no colour literals outside lib/theme', () {
    final literal = RegExp(
      r'\bColor\(\s*0x|\bColor\.from(ARGB|RGBO)\b|\bColors\.(?!transparent\b)\w+',
    );
    final found = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll(r'\', '/');
      if (path.startsWith('lib/theme/')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (literal.hasMatch(lines[i])) {
          found.add('$path:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
