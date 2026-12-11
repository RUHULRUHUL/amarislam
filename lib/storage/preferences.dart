import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

/// Typed access to the user's settings. Everything lives in one Hive box and
/// every getter has a default, so a missing or unknown value is never fatal.
class Preferences {
  Preferences(this.box);

  static const boxName = 'preferencesBox';

  static const _language = 'language';
  static const _digits = 'digits';
  static const _themeMode = 'themeMode';
  static const _accent = 'accent';
  static const _textScale = 'textScale';
  static const _arabicScale = 'arabicScale';
  static const _showBangla = 'showBangla';
  static const _showEnglish = 'showEnglish';
  static const _boldText = 'boldText';
  static const _reduceMotion = 'reduceMotion';
  static const _onboarded = 'onboardingDone';

  static const minScale = 0.85;
  static const maxScale = 1.6;

  final Box<dynamic> box;

  T _enum<T extends Enum>(String key, List<T> values, T fallback) {
    final stored = box.get(key);
    return values.firstWhere((v) => v.name == stored, orElse: () => fallback);
  }

  bool _bool(String key, bool fallback) {
    final stored = box.get(key);
    return stored is bool ? stored : fallback;
  }

  double _scale(String key) {
    final stored = box.get(key);
    return stored is num ? stored.toDouble().clamp(minScale, maxScale) : 1;
  }

  /// Null until the user (or a migration) has chosen one.
  AppLanguage? get language {
    final stored = box.get(_language);
    for (final l in AppLanguage.values) {
      if (l.name == stored) return l;
    }
    return null;
  }

  Future<void> setLanguage(AppLanguage v) => box.put(_language, v.name);

  DigitStyle get digits => _enum(_digits, DigitStyle.values, DigitStyle.auto);
  Future<void> setDigits(DigitStyle v) => box.put(_digits, v.name);

  ThemeMode get themeMode =>
      _enum(_themeMode, ThemeMode.values, ThemeMode.system);
  Future<void> setThemeMode(ThemeMode v) => box.put(_themeMode, v.name);

  AccentPreset get accent =>
      _enum(_accent, AccentPreset.values, AccentPreset.green);
  Future<void> setAccent(AccentPreset v) => box.put(_accent, v.name);

  double get textScale => _scale(_textScale);
  Future<void> setTextScale(double v) => box.put(_textScale, v);

  double get arabicScale => _scale(_arabicScale);
  Future<void> setArabicScale(double v) => box.put(_arabicScale, v);

  bool get showBangla => _bool(_showBangla, true);
  Future<void> setShowBangla(bool v) => box.put(_showBangla, v);

  bool get showEnglish => _bool(_showEnglish, true);
  Future<void> setShowEnglish(bool v) => box.put(_showEnglish, v);

  bool get boldText => _bool(_boldText, false);
  Future<void> setBoldText(bool v) => box.put(_boldText, v);

  bool get reduceMotion => _bool(_reduceMotion, false);
  Future<void> setReduceMotion(bool v) => box.put(_reduceMotion, v);

  bool get onboardingDone => _bool(_onboarded, false);
  Future<void> setOnboardingDone() => box.put(_onboarded, true);
}
