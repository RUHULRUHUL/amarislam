import 'package:flutter/material.dart';

/// Dark theme and accent colours are added in Phase 2.
abstract final class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}
