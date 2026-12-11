# Traceability matrix

Plan requirement, where it is built, and how it is checked. "Phone" means the release or dev build on the Infinix X6885, 2026-12-11; screenshots in `docs/phase2/screenshots/`.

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
