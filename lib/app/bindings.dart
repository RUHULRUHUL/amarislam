import 'dart:io';

import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/core/firebase_service.dart';
import 'package:amarislam/data/sync/content_cache.dart';
import 'package:amarislam/data/sync/delta_sync_backend.dart';
import 'package:amarislam/data/sync/firestore_sync_source.dart';
import 'package:amarislam/data/sync/sync_engine.dart';
import 'package:amarislam/data/sync/sync_meta_store.dart';
import 'package:amarislam/data/sync/sync_usage.dart';
import 'package:amarislam/features/content/synced_hadiths.dart';
import 'package:amarislam/features/explore/video_gateway.dart';
import 'package:amarislam/features/explore/videos.dart';
import 'package:amarislam/features/quiz/quiz.dart';
import 'package:amarislam/notifications/notification_gateway.dart';
import 'package:amarislam/notifications/reminder_refill.dart';
import 'package:amarislam/notifications/reminder_service.dart';
import 'package:amarislam/notifications/reminder_settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/content/daily_hadith.dart';
import 'package:amarislam/features/quran/audio/audio_cache.dart';
import 'package:amarislam/features/quran/audio/quran_audio.dart';
import 'package:amarislam/features/quran/quran_repository.dart';
import 'package:amarislam/features/quran/reading_store.dart';
import 'package:path_provider/path_provider.dart';
import 'package:amarislam/features/home/home_controller.dart';
import 'package:amarislam/features/home/home_layout.dart';
import 'package:amarislam/features/prayer/prayer_controller.dart';
import 'package:amarislam/features/ramadan/fasting_store.dart';
import 'package:amarislam/features/tasbih/tasbih_controller.dart';
import 'package:amarislam/features/tasbih/tasbih_store.dart';
import 'package:amarislam/features/games/games_store.dart';
import 'package:amarislam/features/games/letters_controller.dart';
import 'package:amarislam/features/profile/profile_controller.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:amarislam/features/settings/settings_controller.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:amarislam/storage/preferences.dart';
import 'package:amarislam/theme/theme_controller.dart';
import 'package:get/get.dart';

class DependencyInjection extends Bindings {
  @override
  void dependencies() {
    registerSettings(HiveHelper().preferences);
    Get.put(ConnectivityService(), permanent: true);
    Get.put(ProfileController(), permanent: true);
    final hive = HiveHelper();
    registerQuran(
      store: ReadingStore(
        progress: hive.progressBox,
        misc: hive.miscBox,
        bookmarks: hive.bookmarkBox,
      ),
      cache: AudioCache(
        () async => Directory(
          '${(await getApplicationSupportDirectory()).path}/recitation',
        ),
      ),
    );
    final contentCache = ContentCache(hive.cacheBox);
    final engine = FirebaseService.ready
        ? SyncEngine(
            backend: DeltaSyncBackend(
              FirestoreSyncSource(FirebaseFirestore.instance),
            ),
            meta: SyncMetaStore(hive.syncMetaBox),
            cache: contentCache,
            usage: SyncUsageStore(hive.syncMetaBox),
          )
        : null;
    final hadiths = SyncedHadiths(contentCache, engine);
    final content = ContentRepository(synced: hadiths);
    registerContent(
      favourites: ContentFavourites(hive.miscBox),
      repository: content,
    );
    Get.put(
      DailyHadith(
        hive.cacheBox,
        hadiths,
        fetch: FirebaseService.ready
            ? firestoreDailyFetch(FirebaseFirestore.instance)
            : null,
        showPending: content.showPending,
      ),
      permanent: true,
    );
    Get.put(
      QuizRepository(
        contentCache,
        engine,
        showPending: content.showPending,
        hadithIds: () => {
          for (final i in hadiths.read(showPending: content.showPending).items)
            i.id,
        },
      ),
      permanent: true,
    );
    Get.put(QuizHistory(hive.progressBox), permanent: true);
    registerVideos(
      repository: VideoRepository(
        contentCache,
        engine,
        showPending: content.showPending,
      ),
      progress: VideoProgress(hive.progressBox),
    );
    final prayer = Get.put(PrayerController(hive.preferences), permanent: true);
    final reminders = ReminderSettings(hive.preferences.box);
    Get.put(reminders, permanent: true);
    Get.put(
      ReminderService(
        gateway: LocalNotificationGateway(),
        refill: const WorkmanagerRefill(),
        settings: reminders,
        prayer: prayer,
      ),
      permanent: true,
    );
    Get.put(FastingStore(hive.progressBox), permanent: true);
    Get.put(TasbihStore(hive.progressBox), permanent: true);
    Get.put(GamesStore(hive.progressBox), permanent: true);
    Get.lazyPut(() => LettersController(Get.find<GamesStore>()), fenix: true);
    Get.lazyPut(() => TasbihController(Get.find<TasbihStore>()), fenix: true);
    // fenix: recreate after GetX disposes them along with a route.
    Get.put(HomeLayout(hive.preferences.box), permanent: true);
    Get.lazyPut(() => HomeController(), fenix: true);
    Get.lazyPut(() => QuranController(), fenix: true);
  }

  /// Quran text, reading data and audio. Call after [registerSettings].
  static void registerQuran({
    required ReadingStore store,
    required AudioCache cache,
  }) {
    Get.put(QuranRepository(), permanent: true);
    Get.put(store, permanent: true);
    Get.put(QuranAudio(Get.find<Preferences>(), cache), permanent: true);
  }

  /// Learning content and the items the user saved.
  static void registerContent({
    required ContentFavourites favourites,
    ContentRepository? repository,
  }) {
    Get.put(repository ?? ContentRepository(), permanent: true);
    Get.put(favourites, permanent: true);
  }

  /// Videos of the Explore tab.
  static void registerVideos({
    required VideoRepository repository,
    required VideoProgress progress,
    VideoGateway gateway = const VideoGateway(),
  }) {
    Get.put(repository, permanent: true);
    Get.put(progress, permanent: true);
    Get.put(gateway, permanent: true);
  }

  /// Language, theme and settings. Needed before the first frame.
  static void registerSettings(Preferences prefs) {
    Get.put(prefs, permanent: true);
    Get.put(LocaleController(prefs), permanent: true);
    Get.put(ThemeController(prefs), permanent: true);
    Get.put(SettingsController(prefs), permanent: true);
  }
}
