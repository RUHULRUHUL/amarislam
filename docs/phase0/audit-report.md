# Phase 0 — Audit report

Date: 2026-12-11 · Code: commit `1d9a4a5` · Device: Infinix X6885, Android 16.

## Verdict

The release APK builds, installs and opens. The baseline is **not clean**: 1 test fails, `flutter analyze` is not clean, the Quran data is incomplete and partly corrupted, and audio does not work in release builds.

## Baseline results (app code untouched)

| Check | Result |
|---|---|
| `flutter pub get` | Pass |
| `flutter analyze` | 104 issues: 0 errors, 11 warnings, 93 info |
| `dart format` (check only) | Fail: 44 files would change (count includes the new test before it was formatted) |
| `flutter test` (original) | Fail: `test/widget_test.dart` is the default counter test |
| `flutter test test/arabic_integrity_test.dart` (new) | Pass, 3 of 3 |
| `flutter build apk --release` | Pass, 59,226,480 bytes (56.5 MB). Kotlin incremental-cache stack traces in the log (project on `D:`, pub cache on `C:`); the build still succeeds |
| Install and cold start on device | Pass, 1.2 s |

## Findings

### Critical
1. **Bengali letters inside Quran Arabic text** (`assets/json/quran.json`):
   - 1:4 has U+09AE (Bengali MA) where Arabic meem U+0645 belongs. Visible as a broken glyph on the device (`screenshots/06-surah1.png`).
   - 1:7 has U+0997 (Bengali GA) where Arabic ghain U+063A belongs.
   - Fix from a verified source, not by hand typing, then regenerate the integrity fixture. Only these two non-Arabic characters were found by script; the rest of the text has **not** been proofread.
2. **Quran data is incomplete:** 12 of 6236 ayahs (surah 1: 7 of 7; surah 2: 5 of 286). Other surahs show "Content not available yet" (`08-surah3-empty.png`).
3. **No `INTERNET` permission in the release APK.** Audio fails: `SecurityException: Permission denied (missing INTERNET permission?)`. Only the debug and profile manifests declare it. Downloaded Google Fonts are affected too.

### High
4. `main.dart` does not `await HiveHelper().init()`. Opening Hadith directly at startup shows a blank grey screen (`11-hadith.png`); from Home it works. The missing `await` is the likely cause (inferred, not traced).
5. Profile image screen has no skip button; a new user cannot continue without choosing a photo.
6. Onboarding text is from a QR scanner app, and "Next" jumps straight past pages 2 and 3.
7. Onboarding runs on every launch (splash always goes to it).
8. Release build is signed with the debug key.

### Medium
9. 13 of 16 Home quick-access items point to routes that do not exist.
10. Explore tab is a placeholder.
11. Settings shows a hard-coded name and `ruhul@example.com`; share, rate and privacy links are placeholders (`com.your.package`, `yourwebsite.com`).
12. Prayer times use fixed Dhaka coordinates.
13. `path_provider` is imported but not declared in `pubspec.yaml`.

## Quran and audio inventory

- `surahs.json`: 114 entries, numbered 1–114, ayah counts total 6236. Fields: `number, nameArabic, nameBangla, nameEnglish, revelationType, numberOfAyahs, numberOfRukus, startPage, searchKeywords` (86 Makki, 28 Madani).
- `quran.json`: list of `{number, ayahs[]}`; ayah fields `number` (global), `numberInSurah`, `textArabic`, `textBangla`, `textEnglish`, `juz`.
- Juz: field exists, but only juz 1 is present. Phase 3 needs full data or a static Juz table.
- Audio: `just_audio` 0.9.46, `ConcatenatingAudioSource`, `https://cdn.islamic.network/quran/audio/128/ar.alafasy/{globalAyahNumber}.mp3`. No offline cache.
- Hadith: 22 hadiths in 11 categories (`useful_hadiths.json`); the book list advertises thousands per collection.

## SDK and build inventory

- Flutter 3.41.8, Dart 3.11.5; AGP 8.11.1, Kotlin 2.2.20, Gradle 8.14, Java 17.
- applicationId `com.bugbd.amarislam.amarislam`, version 1.0.0+1, minSdk 24, targetSdk/compileSdk 36.
- Signing: debug key for release.
- Permissions in release APK: fine location, coarse location, network state.
- Locked versions: get 4.7.3, hive 2.2.3, hive_flutter 1.1.0, just_audio 0.9.46, adhan 2.0.0+1, flutter_compass 0.8.1, geolocator 13.0.4, permission_handler 11.4.0, shared_preferences 2.5.5, share_plus 13.3.1, url_launcher 6.3.3, image_picker 1.2.4, intl 0.20.2, flutter_screenutil 5.9.3, google_fonts 6.3.3.
- Declared but never imported: go_router, flutter_riverpod, easy_localization.

## Routes, controllers, dead code

| Route | Screen | Controller (how created) |
|---|---|---|
| `/splashScreen` | SplashScreen | – |
| `/onbordingScreen` | Onboardscreen | – |
| `/nameSetScreen` | EnterNameScreen | – |
| `/profileSetScreen` | ProfileScreen | – |
| `/bottomNavScreen` | BottomNavScreen | HomeController, QuranController (`lazyPut`) |
| `/settingScreen` | SettingsScreen | SettingsController (`put` in build) |
| `/qiblaScreen` | QiblaScreen | QiblaController (`put`) |
| `/tasbih` | TasbihScreen | TasbihController (`put` in build) |
| `/hadith` | HadithScreen | HadithController (`put`) |

Surah detail and Hadith list/detail open with `Get.to` (no named route). SurahDetailsController is created in the surah screen.

Dead navigation: `/quran /dua /namaz /history /dream /names-of-allah /calendar /zakat /daily-amal /quiz /hajj-umrah /audio /quotes`.

Files never imported: `view/Onboarding.dart`, `core/constant/app_icon.dart`, `core/constant/app_string.dart`, `models/constant/app_icon.dart`. QR-app leftovers: `core/model/qr_history_item.dart`, scan settings in `AppSettings`.

## Not covered

- No emulator smoke test: the owner asked for the physical phone only.
- Offline behaviour, bookmarks, search, Hadith list/detail and Settings toggles were not exercised. Use the regression checklist.

## Schedule re-baseline

The plan assumes complete Quran data. It is not there, so sourcing and verifying it is new work.

- Add about 1 week to Phase 3 (3 → 4 weeks) for licensed data and verification.
- Plan total: two tracks 24 → 25 weeks; single track 33 → 34 weeks. These assume the plan's team of two developers plus one QA/content person.

## Recommended first fixes (need owner approval)

1. Correct 1:4 and 1:7 from a verified Quran source.
2. Add the `INTERNET` permission to the main manifest.
3. `await` Hive initialisation.
4. Add a skip button to the profile image screen.
