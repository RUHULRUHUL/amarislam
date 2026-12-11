import 'dart:convert';
// Starts the real app widget around one screen, with fake device services.
import 'dart:async';
import 'dart:io';

import 'package:amarislam/app/app.dart';
import 'package:amarislam/app/bindings.dart';
import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/home/home_controller.dart';
import 'package:amarislam/features/profile/profile_controller.dart';
import 'package:amarislam/features/quran/audio/audio_cache.dart';
import 'package:amarislam/features/quran/models/bookmark_model.dart';
import 'package:amarislam/features/quran/reading_store.dart';
import 'package:amarislam/features/qibla/qibla_controller.dart';
import 'package:amarislam/localization/app_language.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _assets = [
  'assets/json/surahs.json',
  'assets/quran/meta.json',
  'assets/quran/1.json',
  'assets/quran/2.json',
  'assets/json/hadith_books.json',
  'assets/json/useful_hadiths.json',
];

late Directory _dir;
var _boxCount = 0;

/// Call once per test file.
void useAppStorage() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    _dir = Directory.systemTemp.createTempSync('amarislam_widget');
    await HiveHelper().init(path: _dir.path);
    await initializeDateFormatting();
    await _loadFonts();
  });
  tearDownAll(() async {
    await Hive.close();
    _dir.deleteSync(recursive: true);
  });
}

Future<void> _loadFonts() async {
  const families = {
    'Amiri': ['Amiri-Regular', 'Amiri-Bold'],
    'HindSiliguri': [
      'HindSiliguri-Regular',
      'HindSiliguri-Medium',
      'HindSiliguri-Bold',
    ],
    'Poppins': [
      'Poppins-Regular',
      'Poppins-Medium',
      'Poppins-SemiBold',
      'Poppins-Bold',
    ],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

/// A fixed location so the Qibla screen can be shown without sensors.
class _FakeQibla extends QiblaController {
  @override
  Future<void> checkPermissionsAndFetchLocation() async {
    currentPosition.value = Position(
      latitude: 23.8103,
      longitude: 90.4125,
      timestamp: DateTime(2026),
      accuracy: 1,
      altitude: 0,
      altitudeAccuracy: 1,
      heading: 0,
      headingAccuracy: 1,
      speed: 0,
      speedAccuracy: 0,
    );
    calculateQibla(23.8103, 90.4125);
    direction.value = 0;
    isLoading.value = false;
  }
}

/// The content files as they were before review: every item pending.
Future<String> contentAsDrafts(String path) async {
  final data =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  for (final item in data['items'] as List) {
    (item as Map<String, dynamic>)
      ..['reviewStatus'] = 'pending'
      ..['reviewer'] = null;
  }
  return jsonEncode(data);
}

/// A 360x640 phone by default: the small screen is where text overflows.
Future<Preferences> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  AppLanguage language = AppLanguage.en,
  ThemeMode theme = ThemeMode.light,
  double systemTextScale = 1,
  Size size = const Size(360, 640),
  Stream<List<ConnectivityResult>>? network,
  bool showPending = true,
  Future<String> Function(String path)? loadContent,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = systemTextScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  late Preferences prefs;
  late ReadingStore store;
  late ContentFavourites favourites;
  await tester.runAsync(() async {
    // In memory, so writes made by the widgets finish inside the test.
    prefs = Preferences(
      await Hive.openBox('prefs${_boxCount++}', bytes: Uint8List(0)),
    );
    await prefs.setLanguage(language);
    await prefs.setThemeMode(theme);
    final n = _boxCount++;
    store = ReadingStore(
      progress: await Hive.openBox('progress$n', bytes: Uint8List(0)),
      misc: await Hive.openBox('misc$n', bytes: Uint8List(0)),
      bookmarks: await Hive.openBox<Bookmark>(
        'bookmarks$n',
        bytes: Uint8List(0),
      ),
      clock: () => DateTime(2026, 12, 11, 10, 30),
    );
    favourites = ContentFavourites(
      await Hive.openBox('content$n', bytes: Uint8List(0)),
    );
    for (final asset in _assets) {
      await rootBundle.loadString(asset);
    }
  });

  Get.reset();
  Get.locale = language.locale;
  DependencyInjection.registerSettings(prefs);
  DependencyInjection.registerQuran(
    store: store,
    cache: AudioCache(() async => Directory('${_dir.path}/recitation')),
  );
  // Read from disk: drafts are not bundled in the default (prod) flavor.
  DependencyInjection.registerContent(
    favourites: favourites,
    repository: ContentRepository(
      load: loadContent ?? (path) async => File(path).readAsStringSync(),
      showPending: showPending,
    ),
  );
  Get.put(
    ConnectivityService(
      changes: network ?? const Stream.empty(),
      check: () async => [ConnectivityResult.wifi],
    ),
  );
  Get.put(ProfileController());
  // Fixed time, so screenshots do not change from run to run.
  Get.put(
    HomeController(
      clock: () => DateTime(2026, 12, 11, 10, 30),
      utcOffset: const Duration(hours: 6),
    ),
  );
  Get.put<QiblaController>(_FakeQibla());

  await tester.pumpWidget(MyApp(home: screen));
  await settle(tester);
  return prefs;
}

/// Lets asset loads, images and transitions finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate().toList()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump(const Duration(milliseconds: 400));
}

/// Stops timers owned by controllers. Call at the end of every test.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await Get.delete<HomeController>(force: true);
  Get.reset();
  await tester.pump(const Duration(seconds: 5));
}
