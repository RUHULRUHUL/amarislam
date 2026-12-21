import 'dart:convert';
// Starts the real app widget around one screen, with fake device services.
import 'dart:async';
import 'dart:io';

import 'package:amarislam/app/app.dart';
import 'package:amarislam/app/bindings.dart';
import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/sync_backend.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/explore/video_gateway.dart';
import 'package:amarislam/features/explore/videos.dart';
import 'package:amarislam/features/home/home_controller.dart';
import 'package:amarislam/features/home/home_layout.dart';
import 'package:amarislam/features/prayer/location_gateway.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/qibla/compass_gateway.dart';
import 'package:amarislam/features/qibla/qibla_screen.dart';
import 'package:amarislam/features/ramadan/fasting_store.dart';
import 'package:amarislam/features/tasbih/tasbih_controller.dart';
import 'package:amarislam/features/tasbih/tasbih_store.dart';
import 'package:amarislam/features/games/games_store.dart';
import 'package:amarislam/features/games/letters_controller.dart';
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
  'assets/json/cities.json',
  'assets/json/islamic_events.json',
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

/// Answers without touching the phone.
class FakeLocation extends LocationGateway {
  FakeLocation([this.status = LocationStatus.ok, this.zone]);

  final String? zone;

  @override
  Future<String?> timeZone() async => zone;

  LocationStatus status;
  int asked = 0;

  @override
  Future<LocationResult> current({bool ask = true}) async {
    if (ask) asked++;
    final ok = status == LocationStatus.ok;
    return (
      status: status,
      latitude: ok ? 23.8103 : null,
      longitude: ok ? 90.4125 : null,
    );
  }

  @override
  Future<void> openSettings(LocationStatus status) async {}
}

/// Points north; [available] false is a phone without a compass.
class FakeCompass extends CompassGateway {
  const FakeCompass({this.available = true});

  final bool available;

  @override
  Stream<Heading>? get headings =>
      available ? Stream.value((degrees: 0.0, accuracy: 15.0)) : null;

  @override
  Future<double> declination(double latitude, double longitude) async => 0;
}

/// Shows no real player; tests call [onError] and [onProgress] themselves.
class FakeVideos extends VideoGateway {
  FakeVideos();

  /// Where each video was told to start. The page on screen is the one whose
  /// player [find.byKey] finds: a page being replaced can still rebuild.
  final Map<String, int> starts = {};
  VoidCallback? onError;
  void Function(int position, int duration)? onProgress;

  @override
  Widget thumbnail(String youtubeId) => const VideoPlaceholder();

  @override
  Widget player({
    required String youtubeId,
    required String language,
    required int start,
    required void Function(int position, int duration) onProgress,
    required VoidCallback onPlay,
    required VoidCallback onError,
  }) {
    starts[youtubeId] = start;
    this.onError = onError;
    this.onProgress = onProgress;
    return VideoPlaceholder(key: ValueKey(youtubeId));
  }
}

Map<String, dynamic> videoJson(
  String youtubeId, {
  String category = 'quran',
  String language = 'bn',
  String? series,
  int order = 0,
}) => {
  'youtubeId': youtubeId,
  'title': {'en': 'Video $youtubeId', 'bn': 'ভিডিও $youtubeId'},
  'description': {'en': 'About $youtubeId'},
  'channel': 'Test channel',
  'category': category,
  'categoryTitle': {'en': 'Category $category'},
  'language': language,
  'series': ?series,
  if (series != null) 'seriesTitle': {'en': 'Series $series'},
  'order': order,
  'reviewStatus': 'pending',
};

final sampleVideos = {
  'a': videoJson('aaaaaaaaaaa', series: 's', order: 1),
  'b': videoJson('bbbbbbbbbbb', series: 's', order: 2),
  'c': videoJson('ccccccccccc', category: 'quran', order: 3),
  'd': videoJson('ddddddddddd', category: 'salah', language: 'en', order: 4),
};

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
  LocationGateway? location,
  Map<String, Map<String, dynamic>> videos = const {},
  VideoGateway? videoGateway,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = systemTextScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  late Preferences prefs;
  late ReadingStore store;
  late ContentFavourites favourites;
  late FastingStore fasting;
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
    fasting = FastingStore(await Hive.openBox('fast$n', bytes: Uint8List(0)));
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
  final videoCache = ContentCache(
    await Hive.openBox('videos${_boxCount++}', bytes: Uint8List(0)),
  );
  await videoCache.apply(VideoRepository.module, [
    for (final v in videos.entries) RemoteRecord(v.key, v.value),
  ]);
  DependencyInjection.registerVideos(
    repository: VideoRepository(videoCache, null, showPending: showPending),
    progress: VideoProgress(
      await Hive.openBox('watched${_boxCount++}', bytes: Uint8List(0)),
    ),
    gateway: videoGateway ?? FakeVideos(),
  );
  Get.put(
    ConnectivityService(
      changes: network ?? const Stream.empty(),
      check: () async => [ConnectivityResult.wifi],
    ),
  );
  Get.put(ProfileController());
  Get.put(fasting);
  final tasbihStore = TasbihStore(
    await Hive.openBox('tasbih${_boxCount++}', bytes: Uint8List(0)),
  );
  Get.put(tasbihStore);
  Get.put(TasbihController(tasbihStore, haptics: false));
  final gamesStore = GamesStore(
    await Hive.openBox('games${_boxCount++}', bytes: Uint8List(0)),
  );
  Get.put(gamesStore);
  Get.put(LettersController(gamesStore));
  // Fixed time, so screenshots do not change from run to run.
  // 10:30 in Dhaka, wherever the tests run.
  Get.put(
    PrayerController(
      prefs,
      gateway: location ?? FakeLocation(),
      clock: () => DateTime.utc(2026, 12, 11, 4, 30),
      utcOffset: const Duration(hours: 6),
    ),
  );
  Get.put(HomeLayout(prefs.box));
  Get.put(HomeController());
  // It asks for the location when created, as opening the screen does.
  if (screen is QiblaScreen) {
    Get.put(QiblaController(compass: const FakeCompass()));
  }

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
