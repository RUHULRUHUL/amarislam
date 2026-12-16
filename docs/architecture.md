# Architecture

Flutter + GetX. Feature-first, with shared layers.

```
lib/
  app/            app widget, routes, bindings, bottom-navigation shell
  core/           result/failure, logger, error handler, connectivity, shared widgets
  domain/         repository and data-source contracts
  data/           repository implementations
  storage/        Hive boxes and schema migrations
  features/<x>/   screens, controllers and models of one feature
  theme/          colour tokens, fonts, ThemeData, theme controller
  localization/   en/bn/ar strings, language controller, digit and date formats
  sync/           Phase 8
  notifications/  Phase 10
```

## Rules

1. Features depend on `core`, `domain`, `storage`, `theme`. Cross-feature navigation goes through named routes in `app/routes.dart`.
2. **Repositories own caching.** Controllers ask a repository and handle `Ok` / `Err`; they do not decide where data comes from. Existing controllers still read assets directly; each moves to a repository in the phase that reworks its feature.
3. **Never query a server or open storage inside `build()`.**
4. Log only through `AppLog`. No names, locations, reading history, tokens or content.
5. Every loading, empty and error state uses the widgets in `core/widgets/state_views.dart`.
6. Quran Arabic text is never altered. `test/arabic_integrity_test.dart` enforces it.
7. Every user-facing string is a key used with `.tr`, present in `en.dart`, `bn.dart` and `ar.dart`. `test/no_literal_ui_strings_test.dart` fails on literals.
8. Colours come from `context.colors` (`docs/theme-tokens.md`). `test/no_hardcoded_colors_test.dart` enforces it.
9. Layouts use directional values (`EdgeInsetsDirectional`, `AlignmentDirectional`, `TextAlign.start`) so Arabic mirrors. Arabic content sets `textDirection: TextDirection.rtl` itself.
10. Numbers, times and dates shown to the user go through the helpers in `localization/locale_controller.dart`.

## Language and settings

`Preferences` (Hive `preferencesBox`) is the only store for settings. `LocaleController` and `ThemeController` expose them and apply changes without a restart. Do not call `Get.updateLocale`; use `LocaleController.setLanguage`.

## Controller disposal checklist (check in review)

- Every `StreamSubscription`, `Timer`, `Worker`, `AudioPlayer`, animation and text/scroll controller is cancelled or disposed in `onClose` / `dispose`.
- Long-lived services are `permanent: true`; shell controllers use `lazyPut(..., fenix: true)`.

## Routes

Every linkable screen has a named route. Items use path parameters: `/quran/:surah`, `/hadith/category/:categoryId`. Unknown routes show "coming soon".

## Storage

Boxes: `settingsBox`, `bookmarkBox`, `hadithBookmarkBox`, `miscBox`, `cacheBox`, `progressBox`, `syncMetaBox`, `preferencesBox`, `historyBox` (legacy). Schema changes are a new entry in `HiveHelper.migrations`; never edit a shipped one.

## Quran

- Data: `assets/quran/<surah>.json` and `meta.json` (Juz starts, sources). Never edit by hand; rebuild with `python -I tool/build_quran_data.py <download folder> <repo root>`, which also rewrites the integrity fixture.
- `QuranRepository` parses one surah at a time. The search index is built on first search in a background isolate.
- `ReadingStore` holds last read (`miscBox`), bookmarks (`bookmarkBox`, key `surah_ayah`), favourites, progress and daily goal (`progressBox`).
- `QuranAudio` is the one player. A surah screen stops recitation when it closes. `AudioCache` keeps played files in the app support folder and removes the oldest past the user's limit.

## Prayer, Qibla, calendar, Ramadan

- `PrayerSchedule` (pure Dart) is the only place times are calculated. Times are clock readings at the place, held in UTC `DateTime`s; `DayTimes.instant` gives the real moment. Phase 10 schedules reminders from it.
- `PrayerController` holds the location (device, chosen city, or Dhaka until one is given), method, Asr rule and minute corrections. Permission is asked only from a button, or on opening Qibla.
- Unless the user chose them, method and Asr rule come from `regional_method.dart`, keyed by time zone (the city's, else the phone's).
- Cities are in `assets/json/cities.json`; a chosen city uses its own time zone. Minute corrections are saved per nearest city (`PrayerController.adjustmentCity`).
- Compass: `CompassGateway`. The plugin reports magnetic north, so `MainActivity` supplies the declination.
- Hijri dates use the Umm al-Qura tables (`hijri` package) plus the user's ±2 day correction. Events are in `assets/json/islamic_events.json`, each with sources.
- Fasts, notes and the daily checklist are in `progressBox` (`fast_<date>`, `check_<date>`).
- Ramadan reading is the `ramadan` content module: `build_content.py --ramadan <download folder> .`.

## Tools (Phase 6)

- Tasbih: `TasbihStore` keeps the counter, laps, target, chosen phrase, daily goal and per-day lap history in `progressBox` (keys `tasbih_*`); an unfinished session is restored on launch. `TasbihController` is registered in bindings (lazy, fenix). Phrases come from the `zikir` content module; no sound.
- Arabic letters: `GamesStore` keeps a Leitner box per letter (`letter_box_<id>`, 0..5), points and the daily-challenge date in `progressBox`. `LettersController` (bindings, lazy fenix) generates tap-only multiple-choice questions, drawing the lowest boxes first. Letters are `assets/json/arabic_letters.json`. Reached from the Learn tab; no Zakat module (removed by the owner).

## Learning content

- `content/<module>.json` holds every item with `reviewStatus`, `reviewer`, `contentVersion` and `references`. Bundled in dev and staging only.
- `assets/content/<module>.json` holds the approved items and is what release builds contain. Do not edit it by hand.
- To approve an item: in `content/`, set `reviewStatus` to `approved` and `reviewer` to the person's name, then run `python -I -X utf8 tool/build_content.py --publish .`. A test fails if the two folders disagree.
- To rebuild from sources: `python -I -X utf8 tool/build_content.py <download folder> .`. An approval is kept only while the item's text is unchanged.
- Quran items store verse numbers; the text comes from `assets/quran/`.
- Salah, Wudu and Ghusl follow the Hanafi method (owner's decision D2); differences go in the item's `note`. Their text lives in `tool/guides.json`; edit it there and rebuild.

## Build flavors

| Flavor | applicationId | Command |
|---|---|---|
| dev | `com.bugbd.amarislam.amarislam.dev` | `flutter run --flavor dev` |
| staging | `….staging` | `flutter run --flavor staging` |
| prod (default) | `com.bugbd.amarislam.amarislam` | `flutter build apk --release` |

## Checks

`dart format lib test`, `flutter analyze`, `flutter test`. CI (`.github/workflows/ci.yml`) runs them plus a debug build on every push.

Screenshot tests (`test/golden_test.dart`) are compared on Windows only, because font rendering differs on the Linux CI machine. After an intended visual change: `flutter test test/golden_test.dart --update-goldens`, then look at the changed images in `test/goldens/`.
