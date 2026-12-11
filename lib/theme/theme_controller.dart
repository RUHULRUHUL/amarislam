import 'package:amarislam/storage/preferences.dart';
import 'package:amarislam/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Light / Dark / System and the accent preset, persisted in Hive.
class ThemeController extends GetxController {
  ThemeController(this._prefs);

  final Preferences _prefs;

  late final mode = _prefs.themeMode.obs;
  late final accent = _prefs.accent.obs;

  Future<void> setMode(ThemeMode value) async {
    mode.value = value;
    await _prefs.setThemeMode(value);
  }

  Future<void> setAccent(AccentPreset value) async {
    accent.value = value;
    await _prefs.setAccent(value);
  }
}
