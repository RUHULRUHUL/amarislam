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
| 0 | Existing project audit | Audit done 2026-12-11. Gate open: baseline not clean, fixture not committed |
| 1 | App foundation | Not started |
| 2 | Localization, theme, settings shell (Gate G2) | Not started |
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
- Release build is signed with the debug key.
- Most Home quick-access items point to routes that do not exist; Explore tab is a placeholder.
- `test/widget_test.dart` is still the default counter test (expected to fail; not run yet).
- `flutter analyze`: 104 issues.
- Unused or leftover code: `go_router`, `flutter_riverpod`, `easy_localization` dependencies (check before removing), QR-app models, duplicate `core/constant` and `models/constant`.
- `path_provider` is imported but not declared in `pubspec.yaml`.

## Log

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
