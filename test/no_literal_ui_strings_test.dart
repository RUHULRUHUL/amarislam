// Fails the build when a widget is given literal text instead of a
// translation key ('key'.tr).
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

/// Named arguments whose value is shown to the user.
const _uiArguments = {
  'text',
  'title',
  'subtitle',
  'label',
  'labelText',
  'hintText',
  'helperText',
  'errorText',
  'tooltip',
  'message',
  'content',
  'semanticLabel',
  'semanticsLabel',
};

/// Calls whose positional strings are shown to the user.
const _uiCalls = {'Text', 'SelectableText', 'snackbar'};

final _letter = RegExp(r'\p{L}', unicode: true);

class _Finder extends RecursiveAstVisitor<void> {
  final found = <AstNode>[];

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (_letter.hasMatch(node.value) && _isShown(node)) found.add(node);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    final fixedText = node.elements
        .whereType<InterpolationString>()
        .map((e) => e.value)
        .join();
    if (_letter.hasMatch(fixedText) && _isShown(node)) found.add(node);
    super.visitStringInterpolation(node);
  }

  bool _isShown(AstNode literal) {
    var node = literal;
    while (node.parent != null) {
      final parent = node.parent!;
      // 'key'.tr and 'key'.trParams(...) are translated.
      if (parent is PropertyAccess && parent.target == node) return false;
      if (parent is MethodInvocation && parent.target == node) return false;
      // Map keys, indexes and comparisons are not shown.
      if (parent is MapLiteralEntry && parent.key == node) return false;
      if (parent is IndexExpression || parent is FunctionBody) return false;
      if (parent is BinaryExpression && parent.operator.lexeme == '==') {
        return false;
      }
      if (parent is NamedExpression &&
          _uiArguments.contains(parent.name.label.name)) {
        return true;
      }
      if (parent is ArgumentList && node is! NamedExpression) {
        final call = parent.parent;
        final name = switch (call) {
          MethodInvocation() => call.methodName.name,
          InstanceCreationExpression() =>
            call.constructorName.type.name2.lexeme,
          _ => '',
        };
        if (_uiCalls.contains(name)) return true;
        if (name == 'trParams') return false;
      }
      node = parent;
    }
    return false;
  }
}

List<String> _scan(String source, String path) {
  final unit = parseString(content: source, path: path);
  final finder = _Finder();
  unit.unit.accept(finder);
  return [
    for (final node in finder.found)
      '$path:${unit.lineInfo.getLocation(node.offset).lineNumber}: '
          '${node.toSource()}',
  ];
}

void main() {
  test('the check catches literal text', () {
    const bad = '''
      f(a) {
        Text('Hello');
        const Text("কুরআন");
        Text(a ? 'Next' : 'start'.tr);
        TextField(decoration: InputDecoration(hintText: 'Search'));
        Text('\${a} verses');
        Get.snackbar('Error', a);
      }
    ''';
    expect(_scan(bad, 'bad.dart'), hasLength(6));
  });

  test('the check allows translated text', () {
    const good = '''
      f(a) {
        Text('hello'.tr);
        Text('verses'.trParams({'count': '\$a'}));
        Text('\${a.tr} • \${a}');
        Text(a['title']);
        Image.asset('assets/images/logo.png');
      }
    ''';
    expect(_scan(good, 'good.dart'), isEmpty);
  });

  test('no widget contains a literal UI string', () {
    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.replaceAll(r'\', '/').startsWith('lib/localization/'))
          ..._scan(file.readAsStringSync(), file.path.replaceAll(r'\', '/')),
    ];
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
