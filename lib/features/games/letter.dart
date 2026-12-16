import 'dart:convert';

import 'package:flutter/services.dart';

/// One Arabic letter, from `assets/json/arabic_letters.json`.
class ArabicLetter {
  const ArabicLetter({
    required this.id,
    required this.glyph,
    required this.translit,
    required this.name,
  });

  final String id;
  final String glyph;
  final String translit;
  final Map<String, String> name;

  String nameIn(String language) => name[language] ?? name['en'] ?? translit;

  static ArabicLetter parse(Map<String, dynamic> json) => ArabicLetter(
    id: json['id'] as String,
    glyph: json['glyph'] as String,
    translit: json['translit'] as String,
    name: (json['name'] as Map).cast<String, String>(),
  );

  static Future<List<ArabicLetter>> load() async {
    final raw = await rootBundle.loadString('assets/json/arabic_letters.json');
    final list = jsonDecode(raw) as List<dynamic>;
    return [for (final e in list) parse((e as Map).cast<String, dynamic>())];
  }
}
