# Traceability matrix

Plan requirement, where it is built, and how it is checked. "Phone" means the release or dev build on the Infinix X6885, 2026-12-11; screenshots in `docs/phase2/screenshots/`.

## Phase 4 — Local learning content (part 1)

| Requirement | Code | Automated check | Phone |
|---|---|---|---|
| Schema: id, localized text, references, review status, reviewer, version | `content/`, `features/content/content_repository.dart` | `content_schema_test` | — |
| Release builds exclude unapproved items | `pubspec.yaml` flavors, `ContentRepository` | `content_schema_test`; prod APK listed | Release build shows "waiting for review" |
| Lazy loader, search, saved items, share, font controls, report issue | `features/content/` | `content_screens_test` (share and report: not covered) | Pass (dev build); offline |
| Duas, Azkar, Kalimas, 99 Names | `content/` | `content_schema_test`, `content_screens_test` | Pass, en/bn/ar, offline |
| Salah guide: steps, rak'ahs, recitations, methodology and differences, checklist | `content/salah.json`, `features/content/` | `content_schema_test`, `content_screens_test` | Pass |
| Animated positions with a still alternative | `features/content/prayer_pose.dart` | `content_screens_test` (reduced motion) | Pass (animated); reduced motion: tests only |
| Wudu and Ghusl guides | `content/wudu.json`, `content/ghusl.json` | same | Pass |
| Recitation audio | — | — | Not built: no licensed source |
| Hajj and Umrah guide: ihram, Umrah, Hajj day by day, references, checklist | `content/hajj.json`, `features/content/` | `content_schema_test`, `content_screens_test` | Pass |
| Manners and daily quotes (Home card removed at owner's request) | `content/manners.json`, `content/quotes.json` | `content_schema_test`, `content_screens_test` | Pass (small set: about 25 items) |
| Zikir phrase library (simple) | `content/zikir.json` | `content_schema_test`, `content_screens_test` | Pass |
| Stories, food | — | — | Skipped by owner (2026-12-12) |

## Phase 2 — Localization, theme and settings shell

| # | Requirement | Code | Automated check | Phone |
|---|---|---|---|---|
| W1 | bn, en, ar resources; no hard-coded UI strings | `lib/localization/` | `translations_test`, `no_literal_ui_strings_test` | 06, 11 |
| W2 | Language switch without restart, saved in Hive | `locale_controller.dart`, `storage/preferences.dart` | `live_switch_test`, `settings_restore_test` | 06, 12 |
| W3 | Arabic RTL; Quran text never altered | `app/app.dart`, screens | `layout_test` (direction), `golden_test`, `arabic_integrity_test` | 06–10 |
| W4 | Quran, Bangla, Latin fonts with fallbacks | `assets/fonts/`, `theme/app_fonts.dart` | `golden_test` | 09, 13 (offline) |
| W5 | Light, Dark, System; accent presets; tokens only; saved | `lib/theme/` | `live_switch_test`, `no_hardcoded_colors_test`, `settings_restore_test` | 11, 20, 21. System mode: tests only |
| W6 | Settings shell: language, theme, accent, font size, reading, accessibility, notification and local-data placeholders, about, privacy link | `features/settings/` | `layout_test`, `golden_test`, `accessibility_test` | 05, 11. Privacy URL is a placeholder |
| W7 | First-launch onboarding: language and theme only | `features/onboarding/` | `live_switch_test`, `golden_test` | 17–19 |
| W8 | Digits and dates per locale, digit style setting | `localization/formatters.dart` | `settings_restore_test`, `live_switch_test` | 07, 12. Digit style override: tests only |
| T1 | Goldens: key screens, en/bn/ar × light/dark | — | `golden_test` (30 images, compared on Windows only) | — |
| T2 | No overflow at 1.3× and 2× text | — | `layout_test` (16 screens × 3 languages × 2 sizes) | Not run |
| T3 | Settings restore after restart | — | `settings_restore_test` | 12, 21 |
| T4 | No `Color(0x…)` outside theme folder | — | `no_hardcoded_colors_test` | — |
| X1 | 48dp targets, TalkBack labels, contrast | — | `accessibility_test` (7 screens, English, light and dark) | TalkBack not run |

## Gate G2

| Condition | Result |
|---|---|
| All screens switch language and theme without restart | Pass (tests, phone) |
| Arabic layout is RTL with no overflow | Pass (tests, phone) |
| Settings restore after restart | Pass (tests, phone) |
| Earlier tests pass | Pass |
| `dart format`, `flutter analyze`, `flutter test` clean | Pass |
| Release build smoke test on a physical device | Pass |
| Release build smoke test on an emulator | **Not run** (owner asked for phone only) |

## Phase 3 — Quran reader and audio

Phone screenshots in `docs/phase3/screenshots/`.

| # | Requirement | Code | Automated check | Phone |
|---|---|---|---|---|
| W1 | 114-surah data behind a repository | `quran_repository.dart`, `assets/quran/` | `arabic_integrity_test`, `quran_test` | 02, 14 (offline) |
| W2 | Surah list and detail, toggles, ayah and Juz navigation | `quran_screen.dart`, `surah_detail_screen.dart` | `golden_test`, `layout_test`, `quran_test` | 01, 15, 21, 22; translation toggle pass |
| W3 | Play, pause, seek, previous/next, repeat, speed, highlight | `audio/quran_audio.dart`, `widgets/player_bar.dart` | `quran_test` (repeat cycle) | Pass, including seek, previous and surah repeat |
| W4 | Audio lifecycle: dispose, focus, interruptions, unplug | `audio/`, `main.dart` (audio session) | — | Exit stops audio, rotation (12). **Call and unplug not run** |
| W5 | Background playback with media notification | `main.dart`, `AndroidManifest.xml` | — | Pass |
| W6 | Last read and resume; bookmarks and favourites | `reading_store.dart` | `quran_test`, `reader_test` | 06, 07, 18, 19 |
| W7 | Search names, text, translations; Arabic without diacritics | `quran_search.dart` | `quran_test` | 23, 24. Arabic: tests only |
| W8 | Font size, line spacing, translation visibility, theme | `widgets/reading_sheet.dart` | `layout_test` | Size, spacing, translation toggle: pass |
| W9 | Reading progress and daily goal | `reading_store.dart`, `widgets/reading_cards.dart` | `quran_test` | 04 (count, progress bar); goal set and kept after restart |
| W10 | User-controlled audio cache, size limit, LRU | `audio/audio_cache.dart`, `settings/quran_settings.dart` | `quran_test` | 16 (offline replay), 30, 31 |
| W11 | Share ayah as text with reference, Arabic unaltered | `ayah_share.dart` | `quran_test` | Share sheet opened, nothing sent |
| T1 | Integrity hashes and counts | — | `arabic_integrity_test` | — |
| T2 | Resume after force stop | — | `reader_test`, `quran_test` | 07 |
| T3 | Goldens in three languages | — | `golden_test` | — |

## Definition of done, Phase 3

| Condition | Result |
|---|---|
| 114 surahs verified | Pass (tests against Tanzil digests) |
| Audio lifecycle works | Background, rotation, exit: pass. Call and unplug: **not run** |
| Bookmarks and last read persist | Pass (tests, phone) |
| Text content opens offline | Pass (phone) |
| `dart format`, `flutter analyze`, `flutter test` clean | Pass |
| Release build smoke test on a physical device | Pass |
| Release build smoke test on an emulator | **Not run** |
