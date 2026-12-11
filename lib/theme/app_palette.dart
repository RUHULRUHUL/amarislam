import 'package:flutter/material.dart';

/// The only place in the app where raw colour values are written.
/// `test/no_hardcoded_colors_test.dart` enforces it.
enum AccentPreset {
  green(Color(0xFF2E7D32)),
  teal(Color(0xFF00796B)),
  blue(Color(0xFF1565C0)),
  purple(Color(0xFF6A3FB5)),
  amber(Color(0xFFB77900));

  const AccentPreset(this.seed);

  final Color seed;
}

abstract final class AppPalette {
  /// Turns a `#RRGGBB` value from bundled content into a colour that stays
  /// readable on the current theme.
  static Color fromContent(String hex, ColorScheme colors) {
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    if (value == null) return colors.primary;
    final color = Color(0xFF000000 | value);
    return colors.brightness == Brightness.dark
        ? Color.lerp(color, colors.onSurface, 0.35)!
        : color;
  }
}
