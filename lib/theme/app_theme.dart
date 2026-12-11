import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// Material 3 theme generated from one accent colour. Widgets read colours
/// from `context.colors`; token meanings are in `docs/theme-tokens.md`.
abstract final class AppTheme {
  static ThemeData build({
    required AccentPreset accent,
    required Brightness brightness,
    String languageCode = 'en',
  }) {
    final colors = ColorScheme.fromSeed(
      seedColor: accent.seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: AppFonts.primaryFor(languageCode),
      fontFamilyFallback: AppFonts.fallbackFor(languageCode),
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
      ),
    );
  }
}

extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
}
