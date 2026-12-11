# Amar Islam — Change History

Plan: `Islamic App — Phase-by-Phase Development Plan.pdf` (Phases 0–13).
Newest entry goes at the top of the log. Read this file before starting any work.

## Working rules

1. Before every phase: ask the owner which phase to start and wait for permission.
2. Execution rule: inspect → implement → run → test → fix → regression test → mark complete.
3. A phase starts only after the previous gate on its track has passed.
4. Gate: `dart format`, `flutter analyze`, `flutter test` clean; release build passes a smoke test on an emulator and a physical device.
5. Quran Arabic text is never altered.
6. Firebase / console settings: use the owner's already-open browser (Phase 7 onwards).
7. After every change, add an entry to this file.

## Phase status

| Phase | Name | Status |
|---|---|---|
| 0 | Existing project audit | Done 2026-12-11, committed `ff6b3e3` |
| 1 | App foundation | Built and tested on phone 2026-12-11. Open: commit, first CI run, tab names (D1) |
| 2 | Localization, theme, settings shell (Gate G2) | Built and tested on phone 2026-12-11. Open: emulator run, CI, privacy policy URL |
| 3 | Quran reader and audio | Not started |
| 4 | Local learning content | Not started |
| 5 | Prayer times, Qibla, Hijri, Ramadan | Not started |
| 6 | Tools and learning games | Not started |
| 7 | Firebase project and security | Not started |
| 8 | Cache and sync engine | Not started |
| 9 | Dynamic content and admin publishing | Not started |
| 10 | Notifications (Gate G10) | Not started |
| 11 | Home dashboard and integration | Not started |
| 12 | Production QA and release (Gate G12) | Not started |
| 13 | Post-launch backlog (optional) | Not started |

## Project snapshot (read on 2026-12-11, commit 1d9a4a5)

- Flutter 3.41.8, Dart 3.11.5. GetX routing and state. Hive + SharedPreferences storage.
- applicationId `com.bugbd.amarislam.amarislam`. AGP 8.11.1, Kotlin 2.2.20, Gradle 8.14.
- Screens: splash, onboarding, name/profile, bottom nav (Dashboard, Quran, Explore, Settings), surah list and detail, Hadith, Qibla, Tasbih.
- Audio: `just_audio`, `https://cdn.islamic.network/quran/audio/128/ar.alafasy/{ayah}.mp3`.
- Prayer times: `adhan` package, Karachi method, Hanafi, location fixed to Dhaka.
- No Firebase yet.

## Known issues (found by reading the code; not fixed yet)

- (open) `assets/json/quran.json` holds only surah 1 (7 ayahs) and surah 2 (5 ayahs). `surahs.json` lists all 114 (6236 ayahs). The plan assumes full local data.
- (fixed 2026-12-11) `lib/main.dart` called `HiveHelper().init()` without `await`.
- (fixed 2026-12-11) Main `AndroidManifest.xml` had no `INTERNET` permission.
- (open) Release build is signed with the debug key.
- Most Home quick-access items point to routes that do not exist; Explore tab is a placeholder.
- (fixed, Phase 1) Default `widget_test.dart` replaced; `flutter analyze` went from 104 issues to 0.
- (fixed, Phase 1) Unused `go_router`, `flutter_riverpod`, `easy_localization` removed; `path_provider` declared.
- (fixed, Phase 2) Two colour files and two image-constant files merged away.
- (open) Leftover QR-app storage models.
- (open) Privacy policy link is a placeholder (`lib/core/constants/app_info.dart`).
- (open) Bangla and Arabic interface text needs review by a native speaker.
- (open) `cached_network_image`, `flutter_svg` and `shimmer` look unused in `pubspec.yaml`.

## Log

### 2026-12-11 — Phase 2: localization, theme, settings shell (approved by owner)
- Interface in Bangla, English and Arabic (right to left). Language, theme and accent change without restart and are saved in Hive (`preferencesBox`).
- Theme: Light, Dark, System; five accent colours; all colours from theme tokens. Fonts Amiri, Hind Siliguri and Poppins are bundled; `google_fonts` removed.
- Settings rebuilt: language, theme, accent, number style, text size, Arabic text size, translation toggles, bold text, reduce motion, notification and local-data placeholders, about, privacy policy.
- First launch is now one screen: language and theme. Name and photo moved to Settings.
- Digits and dates follow the language; digit style can be overridden.
- Old language and dark-mode settings are imported once (storage schema version 2).
- Also fixed: fake "Ruhul Amin" profile in Settings removed; wrong store link; Hadith list loaded data inside `build`; a phone language change overrode the chosen language; white status bar icons on the light Quran header in dark theme; too-small text on the Quran search label and onboarding language names.
- Docs: `docs/theme-tokens.md`, `docs/traceability.md`, architecture, regression checklist, content register.
- Checks: `dart format`, `flutter analyze` (0 issues), 188 tests pass (screenshots, large-text overflow, accessibility, settings restore, Quran text integrity); prod release and dev debug builds pass.
- Phone (Infinix X6885): upgrade kept name, photo, theme and last read; fresh install (dev flavor) onboarding; Arabic RTL; language, theme, accent switch and restore after force stop; surah audio; offline Hadith; Hadith list, Tasbih, Qibla. Screenshots in `docs/phase2/screenshots/`.
- Not done: emulator run (owner asked for phone only), TalkBack by hand, large text by hand, CI.

### 2026-12-11 — Phase 1: app foundation (approved by owner)
- Feature-first folders (`app`, `core`, `domain`, `data`, `storage`, `theme`, `features/*`). Class names unchanged. Four never-imported files deleted.
- Named routes with path parameters: `/quran/:surah`, `/hadith/category/:categoryId`. Missing features show "coming soon".
- Bottom tabs: Home, Quran, Explore, Learn (Hadith, Tasbih), More (Qibla, Settings). This is the plan's proposal for D1; owner to confirm.
- Result/failure types, repository contracts, cache-first repository.
- Hive: new `cacheBox`, `progressBox`, `syncMetaBox`; schema version 1 with migration runner. Existing data kept.
- Shared loading/empty/error/offline/stale widgets, connectivity service, logger that records no personal data, global error handler.
- Flavors `dev`, `staging`, `prod` (default; same applicationId as before).
- CI workflow `.github/workflows/ci.yml` — **not yet run**, needs a push.
- `docs/architecture.md`.
- Checks: `dart format`, `flutter analyze` (0 issues), 25 tests pass; prod release and dev debug builds pass.
- Phone (Infinix X6885): all tabs, surah + audio, Hadith, both deep links, "coming soon", airplane-mode launch, last-read kept across upgrade and restart. Screenshots in `docs/phase1/screenshots/`. Emulator not tested (owner asked for phone only).

### 2026-12-11 — Four urgent fixes (approved by owner), verified on phone
- `assets/json/quran.json`: 1:4 U+09AE → U+0645, 1:7 U+0997 → U+063A. All 7 ayahs of surah 1 now match the Quran.com Uthmani text (`api.quran.com/api/v4/quran/verses/uthmani?chapter_number=1`) exactly.
- Integrity fixture updated for surah 1; added a test that rejects non-Arabic characters in ayahs. 4/4 pass.
- Added `INTERNET` permission; audio plays and advances on the release build.
- `main.dart` now awaits Hive init; opening Hadith directly at startup works.
- Profile image screen has a "Skip" button.
- Still open: only 12 of 6236 ayahs, default `widget_test.dart` fails, other items in the audit report. Not committed.

### 2026-12-11 — Phase 0 (approved by owner)
- Test on the owner's physical phone (Infinix X6885), not the emulator.
- Added `docs/phase0/` (audit report, regression checklist, content register, device matrix, screenshots).
- Added `test/arabic_integrity_test.dart` + `test/fixtures/arabic_integrity.json`; `crypto` dev dependency. No app code changed.
- The fixture records the **current** text, including the two corrupted characters. Regenerate it after the fix.
- Critical: Bengali letters in Quran 1:4 and 1:7; only 12 ayahs of data; no INTERNET permission in release (audio broken). Full list: `docs/phase0/audit-report.md`.
- Waiting for owner: approve fixes, commit, then Phase 1.

### 2026-12-11
- Read the development plan and the project code. Ran `flutter pub get` and `flutter analyze`.
- Created this file. No app code changed.
