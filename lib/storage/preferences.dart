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
  static const _lineSpacing = 'lineSpacing';
  static const _keepAudio = 'keepAudio';
  static const _audioCacheMb = 'audioCacheMb';
  static const _playbackSpeed = 'playbackSpeed';

  static const _prayerPlace = 'prayerPlace';
  static const _prayerMethod = 'prayerMethod';
  static const _hanafiAsr = 'hanafiAsr';
  static const _prayerAdjustments = 'cityAdjustments';
  static const _hijriOffset = 'hijriOffset';

  static const maxHijriOffset = 2;
  static const minScale = 0.85;
  static const maxScale = 1.6;
  static const minLineSpacing = 1.4;
  static const maxLineSpacing = 2.6;
  static const audioCacheSizes = [100, 200, 500];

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

  /// Line height of the Quran text, as a multiple of the font size.
  double get lineSpacing {
    final stored = box.get(_lineSpacing);
    return stored is num
        ? stored.toDouble().clamp(minLineSpacing, maxLineSpacing)
        : 1.8;
  }

  Future<void> setLineSpacing(double v) => box.put(_lineSpacing, v);

  /// Whether played recitation is saved for offline listening.
  bool get keepAudio => _bool(_keepAudio, true);
  Future<void> setKeepAudio(bool v) => box.put(_keepAudio, v);

  int get audioCacheMb {
    final stored = box.get(_audioCacheMb);
    return audioCacheSizes.contains(stored) ? stored as int : 200;
  }

  Future<void> setAudioCacheMb(int v) => box.put(_audioCacheMb, v);

  double get playbackSpeed {
    final stored = box.get(_playbackSpeed);
    return stored is num ? stored.toDouble().clamp(0.5, 2) : 1;
  }

  Future<void> setPlaybackSpeed(double v) => box.put(_playbackSpeed, v);

  bool get onboardingDone => _bool(_onboarded, false);
  Future<void> setOnboardingDone() => box.put(_onboarded, true);

  /// Saved location for prayer times and Qibla; null until one is chosen.
  Map<String, dynamic>? get prayerPlace {
    final stored = box.get(_prayerPlace);
    return stored is Map ? stored.cast<String, dynamic>() : null;
  }

  Future<void> setPrayerPlace(Map<String, dynamic> v) =>
      box.put(_prayerPlace, v);

  /// Null follows the region, for the method and for the Asr rule.
  String? get prayerMethod => box.get(_prayerMethod) as String?;
  Future<void> setPrayerMethod(String v) => box.put(_prayerMethod, v);

  bool? get hanafiAsr => box.get(_hanafiAsr) as bool?;
  Future<void> setHanafiAsr(bool v) => box.put(_hanafiAsr, v);

  Future<void> clearPrayerConvention() =>
      box.deleteAll([_prayerMethod, _hanafiAsr]);

  /// Minute corrections, kept separately for each city.
  Map<String, Map<String, int>> get prayerAdjustments {
    final stored = box.get(_prayerAdjustments);
    if (stored is! Map) return {};
    return {
      for (final e in stored.entries)
        if (e.value is Map)
          e.key as String: (e.value as Map).cast<String, int>(),
    };
  }

  Future<void> setPrayerAdjustments(Map<String, Map<String, int>> v) =>
      box.put(_prayerAdjustments, v);

  /// Days added to the calculated Hijri date to match the local moon sighting.
  int get hijriOffset {
    final stored = box.get(_hijriOffset);
    return stored is int ? stored.clamp(-maxHijriOffset, maxHijriOffset) : 0;
  }

  Future<void> setHijriOffset(int v) => box.put(_hijriOffset, v);
}
