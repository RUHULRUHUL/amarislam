# Regression checklist

Run on a release build: `flutter build apk --release`, then `adb install -r build/app/outputs/flutter-apk/app-release.apk`.

Baseline column: result on 2026-12-11 (Infinix X6885, Android 16).

| # | Step | Expected | Baseline |
|---|---|---|---|
| 1 | `flutter test test/arabic_integrity_test.dart` | Pass | Pass |
| 2 | Cold start | Splash, then onboarding | Pass |
| 3 | Onboarding "Next" | Goes to page 2 | **Fail** (jumps to name screen) |
| 4 | Name screen "skip" | Profile image screen | Pass |
| 5 | Get past profile image without a photo | Possible | **Fail** → fixed 2026-12-11 |
| 6 | Home | Next prayer, countdown, today's times | Pass |
| 7 | Home quick-access items | Each opens a screen | **Fail** (13 of 16 have no route) |
| 8 | Quran tab | 114 surahs listed, last read shown | Pass |
| 9 | Open Al-Fatihah | 7 ayahs, correct Arabic | **Fail** (1:4, 1:7 corrupted) → fixed 2026-12-11 |
| 10 | Open Ali 'Imran | Ayahs shown | **Fail** (no data) |
| 11 | Play Surah | Audio plays | **Fail** (no INTERNET permission) → fixed 2026-12-11 |
| 12 | Search surah by name / number | Filtered list | Not run |
| 13 | Bookmark an ayah, restart | Bookmark kept | Not run |
| 14 | Home → Hadith | Daily hadith and categories | Pass |
| 15 | Hadith category → detail → bookmark | Works, persists | Not run |
| 16 | Qibla | Angle, distance, compass | Pass (permission already granted) |
| 17 | Tasbih | Saved count shown | Pass |
| 18 | Tasbih tap, reset, restart | Count updates and persists | Not run |
| 19 | Explore tab | Content | **Fail** (placeholder; Phase 9) |
| 20 | Settings | Screen opens | Pass (placeholder profile data) |
| 21 | Settings dark mode / language / share | Takes effect | Not run |
| 22 | Airplane mode launch | App opens, text content works | Pass (Phase 1) |

## After Phase 1 (2026-12-11, phone)

- Pass: 1, 6, 8, 9, 11, 14, 22.
- Step 7: missing features now open "coming soon" instead of doing nothing.
- Step 20: Settings is now under More.
- Not re-run: 2–5, 12, 13, 15–18, 21.

## After Phase 2 (2026-12-11, phone)

Steps 2–5 changed: first launch is now one screen (language and theme, "Get started"). Name and photo are under More → Settings → profile card.

- Pass: 1, 2 (fresh dev install), 6, 8, 9, 11, 14, 16, 17 (count kept across upgrade), 21 (language, theme, accent; share not run), 22.
- Step 15: category list opens; detail and bookmark not run.
- Step 20: placeholder profile data removed; the saved name and photo are shown.
- Not run: 7, 10, 12, 13, 18, 19.

Phase 2 steps:

| # | Step | Expected | Result |
|---|---|---|---|
| 23 | Settings → Language → العربية | Changes at once, right to left | Pass |
| 24 | Settings → Theme / Accent | Changes at once | Pass |
| 25 | Force stop, reopen | Same language, theme and accent | Pass |
| 26 | Upgrade over the old app | Name, photo, dark theme and last read kept | Pass |
