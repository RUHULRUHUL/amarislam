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
  theme/          colours and ThemeData
  localization/   Phase 2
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

## Controller disposal checklist (check in review)

- Every `StreamSubscription`, `Timer`, `Worker`, `AudioPlayer`, animation and text/scroll controller is cancelled or disposed in `onClose` / `dispose`.
- Long-lived services are `permanent: true`; shell controllers use `lazyPut(..., fenix: true)`.

## Routes

Every linkable screen has a named route. Items use path parameters: `/quran/:surah`, `/hadith/category/:categoryId`. Unknown routes show "coming soon".

## Storage

Boxes: `settingsBox`, `bookmarkBox`, `hadithBookmarkBox`, `miscBox`, `cacheBox`, `progressBox`, `syncMetaBox`, `historyBox` (legacy). Schema changes are a new entry in `HiveHelper.migrations`; never edit a shipped one.

## Build flavors

| Flavor | applicationId | Command |
|---|---|---|
| dev | `com.bugbd.amarislam.amarislam.dev` | `flutter run --flavor dev` |
| staging | `….staging` | `flutter run --flavor staging` |
| prod (default) | `com.bugbd.amarislam.amarislam` | `flutter build apk --release` |

## Checks

`dart format lib test`, `flutter analyze`, `flutter test`. CI (`.github/workflows/ci.yml`) runs them plus a debug build on every push.
