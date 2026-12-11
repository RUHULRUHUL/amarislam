import 'dart:math';

import 'package:amarislam/features/quran/models/bookmark_model.dart';
import 'package:amarislam/features/hadith/models/hadith_bookmark_model.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:amarislam/storage/migration_runner.dart';

import 'package:amarislam/storage/models/app_settings.dart';
import 'package:amarislam/storage/models/qr_history_item.dart';

class HiveHelper {
  static final HiveHelper _instance = HiveHelper._internal();
  factory HiveHelper() => _instance;
  HiveHelper._internal();

  late Box<QrHistoryItem> _historyBox;
  late Box<AppSettings> _settingsBox;
  late Box<Bookmark> _bookmarkBox;
  late Box<HadithBookmark> _hadithBookmarkBox;
  late Box _miscBox;

  /// Cached remote content, learning progress and sync bookkeeping.
  late Box<dynamic> cacheBox;
  late Box<dynamic> progressBox;
  late Box<dynamic> syncMetaBox;

  Box<dynamic> get miscBox => _miscBox;
  Box<Bookmark> get bookmarkBox => _bookmarkBox;

  /// The user's settings (language, theme, reading and accessibility).
  late Preferences preferences;

  /// Schema changes go here, newest last. Never edit or remove a shipped step.
  static final List<Migration> migrations = [
    // 1: baseline. Data written before versioning is already in this shape.
    Migration(1, () async {}),
    // 2: settings move from SharedPreferences into Hive.
    Migration(2, _importLegacySettings),
  ];

  static Future<void> _importLegacySettings() async {
    final legacy = await SharedPreferences.getInstance();
    final prefs = Preferences(Hive.box(Preferences.boxName));
    final language = switch (legacy.getString('language')) {
      'English' => AppLanguage.en,
      'Bangla' => AppLanguage.bn,
      _ => null,
    };
    if (language != null) await prefs.setLanguage(language);
    if (legacy.getBool('isDarkMode') ?? false) {
      await prefs.setThemeMode(ThemeMode.dark);
    }
  }

  /// [path] is for tests; the app uses the platform documents directory.
  Future<void> init({String? path}) async {
    if (path == null) {
      await Hive.initFlutter();
    } else {
      Hive.init(path);
    }
    _registerAdapters();

    _historyBox = await Hive.openBox<QrHistoryItem>('historyBox');
    _settingsBox = await Hive.openBox<AppSettings>('settingsBox');
    _bookmarkBox = await Hive.openBox<Bookmark>('bookmarkBox');
    _hadithBookmarkBox = await Hive.openBox<HadithBookmark>(
      'hadithBookmarkBox',
    );
    _miscBox = await Hive.openBox('miscBox');
    cacheBox = await Hive.openBox('cacheBox');
    progressBox = await Hive.openBox('progressBox');
    syncMetaBox = await Hive.openBox('syncMetaBox');
    preferences = Preferences(await Hive.openBox(Preferences.boxName));

    await MigrationRunner(meta: _miscBox, migrations: migrations).run();

    // Initialize default settings if empty
    if (_settingsBox.isEmpty) {
      await _settingsBox.put('appSettings', AppSettings());
    }
  }

  void _registerAdapters() {
    void register<T>(TypeAdapter<T> adapter) {
      if (!Hive.isAdapterRegistered(adapter.typeId)) {
        Hive.registerAdapter<T>(adapter);
      }
    }

    register(QrHistoryItemAdapter());
    register(AppSettingsAdapter());
    register(BookmarkAdapter());
    register(HadithBookmarkAdapter());
  }

  int get schemaVersion =>
      _miscBox.get(MigrationRunner.versionKey, defaultValue: 0) as int;

  // ==================== HISTORY ====================

  Future<void> addHistory(QrHistoryItem item) async {
    await _historyBox.put(item.id, item);
  }

  List<QrHistoryItem> getAllHistory() {
    return _historyBox.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  List<QrHistoryItem> getHistoryByType(String type) {
    return _historyBox.values.where((item) => item.type == type).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  Future<void> deleteHistory(String id) async {
    await _historyBox.delete(id);
  }

  Future<void> clearAllHistory() async {
    await _historyBox.clear();
  }

  int get historyCount => _historyBox.length;

  // ==================== SETTINGS ====================

  AppSettings getSettings() {
    return _settingsBox.get('appSettings') ?? AppSettings();
  }

  Future<void> updateSettings(AppSettings settings) async {
    await _settingsBox.put('appSettings', settings);
  }

  Future<void> setVibrate(bool value) async {
    final settings = getSettings();
    settings.vibrateOnScan = value;
    await updateSettings(settings);
  }

  Future<void> setBeep(bool value) async {
    final settings = getSettings();
    settings.beepOnScan = value;
    await updateSettings(settings);
  }

  bool get vibrateOnScan => getSettings().vibrateOnScan;
  bool get beepOnScan => getSettings().beepOnScan;

  // ==================== BOOKMARKS ====================

  Future<void> addBookmark(Bookmark bookmark) async {
    final key = "${bookmark.surahNumber}_${bookmark.ayahNumber}";
    await _bookmarkBox.put(key, bookmark);
  }

  Future<void> removeBookmark(int surahNumber, int ayahNumber) async {
    final key = "${surahNumber}_$ayahNumber";
    await _bookmarkBox.delete(key);
  }

  bool isBookmarked(int surahNumber, int ayahNumber) {
    final key = "${surahNumber}_$ayahNumber";
    return _bookmarkBox.containsKey(key);
  }

  List<Bookmark> getAllBookmarks() {
    return _bookmarkBox.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  Future<void> saveLastRead(int surahNumber, int ayahNumber) async {
    await _miscBox.put('lastReadSurah', surahNumber);
    await _miscBox.put('lastReadAyah', ayahNumber);
  }

  Map<String, int?> getLastRead() {
    return {
      'surah': _miscBox.get('lastReadSurah') as int?,
      'ayah': _miscBox.get('lastReadAyah') as int?,
    };
  }

  // ==================== HADITH BOOKMARKS ====================

  Future<void> addHadithBookmark(HadithBookmark bookmark) async {
    await _hadithBookmarkBox.put(bookmark.hadithId.toString(), bookmark);
  }

  Future<void> removeHadithBookmark(int hadithId) async {
    await _hadithBookmarkBox.delete(hadithId.toString());
  }

  bool isHadithBookmarked(int hadithId) {
    return _hadithBookmarkBox.containsKey(hadithId.toString());
  }

  List<HadithBookmark> getAllHadithBookmarks() {
    return _hadithBookmarkBox.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  // ==================== UTILS ====================

  String generateId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}';
  }
}
