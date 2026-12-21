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
| 3 | Quran reader and audio | Built and tested on phone 2026-12-11. Open: emulator run, CI result, phone-call interruption and headphone unplug |
| 4 | Local learning content | **Done** (owner decision 2026-12-12): Duas, Kalimas, 99 Names, Salah, Wudu, Ghusl, Hajj and Umrah, Manners, Daily Quotes, Zikir. Stories and food skipped by the owner. Published on cited references without scholar review (see log). Open: emulator run, CI result |
| 5 | Prayer times, Qibla, Hijri, Ramadan | Built and tested on phone 2026-12-16. Open: official timetable check, emulator run, CI, location matrix by hand |
| 6 | Tools and learning games | Done (incremental, owner narrowed scope). Module 1 Tasbih and Module 3 Arabic-letter game: built and tested on phone 2026-12-16. Module 2 Zakat: removed at owner's request |
| 7 | Firebase project and security | **Backend done**: both projects created, apps registered, Firebase integrated per flavor, Firestore DBs in asia-south1, Email/Password Auth, rules+indexes deployed and verified live on staging (11 tests) and production (read-only checks). Open (later): GitHub Actions secrets+Environments (CI deploy), App Check, billing alerts |
| 8 | Cache and sync engine | Built with unit tests (branch `phase-8-sync`, committed and pushed, not wired to Firestore). Open: tombstone delivery under the current rules, live wiring (Phase 9), device check of Firestore settings |
| 9 | Dynamic content and admin publishing | In progress (branch `phase-9-content`). Part 1 (sync), Part 2 (Hadith), Part 3 (Daily Hadith) and Part 4 (Quiz) on staging only. Part 5 (Videos) built, not on staging, no videos chosen. Open: video list from the owner, review status of the new hadiths, Stories/Events, production |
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

- (fixed, Phase 3) The app had only 12 ayahs. All 6236 are now in `assets/quran/`.
- (fixed 2026-12-11) `lib/main.dart` called `HiveHelper().init()` without `await`.
- (fixed 2026-12-11) Main `AndroidManifest.xml` had no `INTERNET` permission.
- (open) Release build is signed with the debug key.
- Most Home quick-access items point to routes that do not exist; Explore tab is a placeholder.
- (fixed, Phase 1) Default `widget_test.dart` replaced; `flutter analyze` went from 104 issues to 0.
- (fixed, Phase 1) Unused `go_router`, `flutter_riverpod`, `easy_localization` removed; `path_provider` declared.
- (fixed, Phase 2) Two colour files and two image-constant files merged away.
- (open) Leftover QR-app storage models.
- (open) Recitation: Al Quran Cloud allows personal and educational use, and a reciter may ask a commercial product to remove their audio. Revisit before adding ads or payments.
- (open) Privacy policy link is a placeholder (`lib/core/constants/app_info.dart`).
- (open) Bangla and Arabic interface text needs review by a native speaker.
- (open) `flutter_svg` and `shimmer` look unused in `pubspec.yaml`.

## Log

### 2026-12-21 — Phase 11, part 1: Home cards and customizing (owner: no other reminder schedules; next phase)
- Owner said other reminder schedules (Hadith, Zikir, learning, Ramadan) are not needed, so Phase 10 stops at prayer reminders. Not built from Phase 10: quiet hours, FCM, battery-help screen, adhan sound, other categories. Say so if wanted later.
- Home now draws cards from `HomeLayout` (`home_layout.dart`, Hive settings box, keys `homeOrder`, `homeHidden`): next prayer, today's schedule, continue reading, today's hadith, continue watching, upcoming Islamic date, quick access. Show, hide and drag to reorder in a sheet (tune icon); Reset restores the default. Unknown saved names are ignored; cards added later go to the end.
- New cards in `home_cards.dart`, each independent and reading from data on the phone (no network in `build`): Continue Reading (last ayah, or "start reading"), Today's Hadith (cached; opens the item), Continue Watching (hidden when nothing is unfinished), Upcoming date (next event, days left; opens Calendar).
- The Home bell button was a dead button; it now opens prayer settings (reminders).
- Checks: analyze 0 issues; 477 tests pass (5 new in `test/home_layout_test.dart`); 6 Home golden images regenerated (new Upcoming date card); staging release builds.
- Phone: all cards show real data; the Hadith card and the video card open their pages; drag, hide and restart keep the layout; Reset worked.
- Not built yet in Phase 11: Ramadan banner and Sehri/Iftar countdown, recently opened list, unified search, daily learning challenge, settings completion (storage use, clear cache, clear all data, why-we-use-location page), backup and restore, deep-link audit. Not committed.

### 2026-12-21 — Phase 10, part 1b: exact-alarm opt-in, background refill, travel throttle (owner's reminder spec)
- Exact timing is an opt-in switch in the reminders card. Used only when the user asks **and** the system allows `SCHEDULE_EXACT_ALARM`; otherwise inexact. If the system refuses mid-way (`exact_alarms_not_permitted`) the rest fall back to inexact. Permission changes are picked up on resume and by the refill. `USE_EXACT_ALARM` is not declared anywhere (checked in the merged manifest).
- `workmanager` 0.10.10: one periodic refill every 8 h (battery not low, no network, no location). It reads `reminder_snapshot.json` (written by every sync: place, method, Asr, corrections, choices, texts) and re-plans 14 days, so it repairs time-zone or clock changes and keeps the window full when the app is not opened. It never opens Hive (the app may hold it). Stopped when reminders are off.
- Travel: device location is read once when the app opens, at most every 10 min, and the place only changes after 1 km+ movement, so the reminders are not re-planned for drift. No background location, no `ACCESS_BACKGROUND_LOCATION`. Device place uses the phone's own time zone; a chosen city uses its own.
- Corrections per prayer already existed (per city, persisted, any sign); they re-plan at once.
- Checks: analyze 0 issues; 472 tests pass (15 in `test/reminders_test.dart`); staging release builds.
- Phone: upgrade kept 70 alarms; WorkManager job registered; exact switch opens "Alarms & Reminders", after allowing, alarms show `window=0 exactAllowReason=permission`.
- Limits: force-stop removes all alarms and jobs (Android rule); they return when the app is opened. Time-zone or clock changes while the app is closed are repaired by the refill within ~8 h, not instantly. Travelling while the app stays closed updates only when it is next opened. This phone (Infinix) freezes backgrounded apps and hides their alarms from `dumpsys`, so delivery in the background is not yet confirmed; check Fajr 2026-12-22 about 05:00 (10 min before, exact on). Not committed.

### 2026-12-21 — Phase 10, part 1: prayer reminders (owner chose reminders first, inexact timing)
- Local notices through `flutter_local_notifications` 22.3.3. New `lib/notifications/`: `reminder_planner.dart` (pure plan: 14-day window, stable ids `day*10+prayer`, offsets 0/5/10/15/30 min), `reminder_settings.dart` (Hive, off by default), `notification_gateway.dart` (plugin wrapper + `NoNotifications` fallback), `reminder_service.dart` (serialized sync; resyncs on place/method/Asr/adjustment/language/setting change and on app resume), `reminders_card.dart` (UI in prayer settings).
- Permission: asked only after an explanation dialog; denial keeps the switch off and offers "open settings". Revoking in system settings clears all reminders at the next resume.
- **D8: inexact scheduling** (`inexactAllowWhileIdle`). No exact-alarm permission. A reminder can arrive a few minutes late (the system gave each alarm a 1 h window on the test phone). The app says so under the switch. Exact alarms need `SCHEDULE_EXACT_ALARM` granted by the user; revisit only if owner asks.
- Taps open only allow-listed routes (`/prayer`); cold-start taps wait in `pendingRoute` until Home is up.
- Android: core-library desugaring, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, the two plugin receivers. Settings > Notifications > prayer tile opens prayer settings. 15 new strings in en/bn/ar.
- Checks: analyze 0 issues; 467 tests pass (10 new in `test/reminders_test.dart`); staging release builds.
- Phone (Infinix X6885): switch off by default; explanation dialog, system prompt; deny keeps it off with message; allow schedules 70 distinct alarms (14 days x 5), same 70 after restart and resume; revoke clears them, re-grant and restart brings them back. Channel `prayer_reminders` created.
- **Not verified on phone:** a notice actually arriving and a tap opening Prayer (needs a real prayer time; changing the phone clock was not allowed), reboot survival. Next real chance: Fajr 2026-12-22 about 05:10.
- Not built yet (later Phase 10 parts, need approval): Daily Hadith/Zikir reminders, quiet hours, FCM, battery-help screen, adhan sound. Not committed.

### 2026-12-21 — Phase 9, part 5: Explore videos (owner asked to continue)
- Explore tab: videos synced from `videos`, with search, categories, language filter, saved, continue watching and history (kept on the phone).
- Video page: YouTube's own embedded player (privacy-enhanced domain), related videos, series, share, "Open in YouTube". Messages for offline and for private, removed or non-embeddable videos. Pauses in the background; pauses the Quran recitation when a video starts.
- Pending videos show in dev/staging only, like the other synced content.
- Rules: a video cannot be published without a valid YouTube id, title and category. `publish_content.mjs` also takes `videos` (staging only) and stops if YouTube will not embed one.
- New package: `youtube_player_iframe` (with `webview_flutter`). `cached_network_image` is now used, for thumbnails.
- Checks: `flutter analyze` 0 issues, 457 app tests, 23 rules tests. The tests use a stand-in player.
- Empty Explore screen can be pulled down to ask the server now (otherwise a check waits up to 6 hours).
- Phone (Infinix X6885, staging release over the installed app, Bangla): rules deployed to **staging only**; two TEST videos (Blender open films `test-1`, `test-2`, pending) published there. Pull-to-refresh loaded them; thumbnails, video page, playback, series link and switching videos worked; no Flutter errors in logcat. Production untouched.
- **Not tried on the phone:** fullscreen, rotation, resume position, offline, an unplayable video, saved/history filters. New-video badge (optional in the plan) not built. Test videos still on staging (remove before real content). Not committed.

### 2026-12-19 — Phase 9, part 4: Hadith quiz (owner asked)
- Learn tab: Hadith quiz. 10 random questions per round, choices shuffled, explanation and a link to the source hadith after each answer, score, streak and history kept on the phone.
- `tool/quiz_questions.json`: 28 questions, one per synced hadith, English and Bangla, drafted by Claude. All `pending`, so release builds hide them until reviewed. Arabic shows the English question.
- Questions sync from `quizzes`; one whose hadith has been removed is not asked. Rules: a question cannot be published without hadithId, question, choices and answer. `publish_content.mjs` also takes `quizzes` (staging only).
- Checks: `flutter analyze` 0 issues, 439 app tests, 22 rules tests. Rules deployed and 28 questions published to staging. Phone: full round played (score, streak, last score, source link); no Flutter errors. Added spacing between answer cards after the first look. Offline use not tried. Committed and pushed. **Production untouched.**

### 2026-12-19 — Phase 9, part 3: Daily Hadith (owner asked)
- `daily_content/{yyyyMMdd}` points to a published hadith by `hadithId`; read once a day. Without one, cached hadiths take turns (works offline). The older bundled card shows when no synced hadith may be shown (for example release builds, while items are pending).
- Rules: a missing day reads as empty; drafts stay private; a day cannot be published without `hadithId`.
- `firebase_rules_test/publish_daily.mjs` fills coming days on staging only. Manual step documented in `docs/phase7/firebase-setup.md`. No notification (Phase 10).
- Checks: `flutter analyze` 0 issues, 435 app tests, 21 rules tests. Rules deployed to staging and 14 days (2026-12-19 to 2027-01-01) published there. Phone: the card showed the day's published hadith and opened it; no Flutter errors in logcat. Offline use not tried. Committed and pushed. **Production untouched.**

### 2026-12-19 — Phase 9, part 2: Hadith module on staging (owner asked)
- `tool/build_hadiths.py` + `firebase_rules_test/publish_content.mjs` (staging only, one batch with server timestamps). Published **28 HadeethEnc hadiths** (sahih/hasan, 5 topics) to staging; 1 skipped for lack of translation.
- App: Hadith screen has a "Sourced hadiths (HadeethEnc)" entry that shows synced items with the existing list and item screens. The older bundled hadiths are unchanged.
- Marked `reviewStatus: pending`: visible with a draft notice in dev/staging, **hidden in release builds** until the owner decides on review.
- Rules: a hadith cannot be published without grade and references (deployed to staging).
- Checks: `flutter analyze` 0 issues, 430 app tests, 19 rules tests. Staging read-back: 28 documents. Phone (Infinix X6885, staging release build over the installed app, data kept): synced list, one hadith with grade, reference and draft notice, list still there after a force stop; no Flutter errors in logcat. Offline use not tried. Committed and pushed. **Production untouched.**

### 2026-12-19 — Phase 9: part 1 deployed to staging and tested (owner asked)
- Owner decision: hadiths come from **HadeethEnc**.
- Deployed rules and indexes to `amar-islam-staging` only. Five old indexes remain there (not in the file).
- Live check with the app's query shapes (JavaScript client, not the Dart code): 6/6 passed (version read, paged first sync without the draft, empty removal query, delta after an edit, removal delta, archived document private). Sample documents and the version document removed afterwards.
- Not tested: the Dart `FirestoreSyncSource` on a device. **Production not deployed.**

### 2026-12-18 — Phase 9, part 1: removal list and Firestore sync connection (owner chose the removal list)
- New public `removals` collection (`<module>_<docId>`: module, docId, removedAt). Public read, admin write, no content in it.
- `FirestoreSyncSource` (server reads only) and `DeltaSyncBackend` (removals applied before documents). Not used by any screen yet.
- Indexes now `status + updatedAt` per content collection, plus `removals (module, removedAt)`; the unused `status + contentVersion` ones are dropped from the file (they stay live until deleted in the console).
- Publishing procedure updated in `docs/phase7/firebase-setup.md`. Console edits set `updatedAt` by hand, so a wrong time can make phones miss a change.
- Rules test now takes the emulator address from the environment (port 8080 was taken on this PC).
- Checks: `flutter analyze` 0 issues, 429 app tests, 18 rules tests. **Rules and indexes not deployed.** Not committed.

### 2026-12-18 — Phase 8, part 4: cache controls (approved by owner)
- `SyncEngine.clearCache()` removes synced content and its sync state; bookmarks, progress and usage counters are kept. A sync running during a clear writes nothing back. No settings button yet (Phase 11).
- Size limit 20 MB (default): other modules are dropped, least recently synced first, and download again when next synced.
- Per-module counters for reads and approximate bytes (`SyncUsageStore`). The engine makes no writes, so the writes counter stays 0.
- Firestore's own persistence is switched off in `FirebaseService` (Hive is the only content cache).
- Checks: `flutter analyze` 0 issues, 427 tests pass. Not run on a device.

### 2026-12-18 — Phase 8, parts 1-3: sync engine (approved by owner, incremental)
- Owner decisions: build the engine with unit tests only (no live Firestore wiring, no visible change); approve part by part.
- `lib/data/sync/`: per-module `SyncMeta` in `syncMetaBox`; `RequestCoordinator` (merges simultaneous calls); `BackoffPolicy`; `SyncBackend` contract; `ContentCache` in `cacheBox`; `SyncEngine` (check only when due, same version = no collection query, paginated delta, version advances only after every page is stored, tombstones, forced retry).
- `deltaCursor` is the position after the last successful sync, not a resume point: pages are held until all arrive.
- Open before live wiring: the rules let the public read `published` documents only, so the app cannot read an archived document to learn it was removed. Tombstones need another route (for example a public removal list), and the indexes need `updatedAt` for delta queries.
- Checks: `flutter analyze` 0 issues, 423 tests pass. Not committed.

### 2026-12-18 — Phase 7: Firebase project and security — repo side (started by owner)
- Owner decisions: D5 region **asia-south1 (Mumbai)**; D4 admin tooling = **documented console editing** (no web admin for v1.0); separate **staging** and **production** projects. Owner chose to build the repo side first; console steps still to do in their browser.
- Added, all in version control: `firestore.rules`, `firestore.indexes.json`, `firebase.json`, `.firebaserc` (placeholder project IDs `amarislam-staging` / `amarislam-prod`).
- Rules model: public clients read **published only** (draft/review/rejected/archived never returned); no unauthenticated create/update/delete; admin writes (active `admin_users` record) validated for audit envelope, legal status transitions and immutable `createdBy`/`createdAt`, server-stamped author/time; `admin_users` sealed from all clients (console/Admin SDK only); `user_progress` private to its owner; `app_meta` public-read/admin-write; default deny.
- Rules test suite `firebase_rules_test/` (Node, `@firebase/rules-unit-testing` + Firebase Emulator Suite): **14 tests pass** — published read ok, draft read denied, public/non-admin write denied, admin create ok, create-as-archived denied, forged author denied, valid transition ok, invalid transition denied, immutable-field change denied, admin_users unreadable (anon + signed-in), app_meta read/write split, own-vs-other user_progress.
- CI: new `firestore-rules` job in `.github/workflows/ci.yml` (runs the emulator suite). New `.github/workflows/firebase-deploy.yml` — staging auto on rules/index change to master, production by gated manual run (needs `production` GitHub Environment with required reviewer; service-account JSON in Actions secrets).
- Secrets: `google-services.json`, service-account JSON and emulator debug logs gitignored; nothing privileged in the repo.
- Owner guide `docs/phase7/firebase-setup.md`: console checklist, FlutterFire step (deferred until the console apps exist), secrets handling, the D4 editor procedure (audit fields + status transitions), how to run the tests.
- Not done yet (needs owner's browser): create projects, add Android app, `google-services.json`, create Firestore in asia-south1, enable Auth/App Check, billing alerts; then `flutterfire configure` and verify init per flavor. No Flutter/Dart code changed, so the app build is unaffected.

### 2026-12-18 — Phase 7: console projects + Firebase integration (owner did console, continued)
- Owner created projects **amar-islam-staging** and **amar-islam-production**, registered an Android app in each under the same base package `com.bugbd.amarislam.amarislam` (debug SHA-1 added), and placed `google-services.json` for staging and production.
- Because both projects use the base package name, integration uses the **native per-flavor google-services.json** (not a generated `firebase_options.dart`, which cannot target two projects). Files: `src/dev/` + `src/staging/` → staging project, `src/prod/` → production project (owner's prod file moved from `src/production/`; dev is a copy of staging's).
- **applicationId change:** removed the `.dev` and `.staging` suffixes so each flavor's id matches its registered Firebase app. **prod is unchanged** (`com.bugbd.amarislam.amarislam`). Trade-off: dev/staging/prod no longer install side by side (told apart by app label only).
- Gradle: Google Services plugin added in `android/settings.gradle.kts` and `android/app/build.gradle.kts`; `minSdk` raised to 23 (Firebase Auth/Firestore need 23+).
- Dart: added `firebase_core`, `cloud_firestore`, `firebase_auth`; `FirebaseService.init()` (`lib/core/firebase_service.dart`) called in `main.dart` before Hive — best-effort, app still opens offline if Firebase is down.
- CI: `google-services.json` stays gitignored; the dev build step now writes it from secret `GOOGLE_SERVICES_JSON_DEV_BASE64` (base64 of the staging dev file; owner must add this secret in GitHub).
- Checks: `dart format` clean, `flutter analyze` 0 issues, **396 tests pass**. Built `assembleStagingDebug` and `assembleProdDebug`; generated resources confirm staging build → `project_id amar-islam-staging`, prod build → `project_id amar-islam-production` (distinct google_app_id each).
- Still open: Firestore databases not yet created in the console (region asia-south1), Auth provider not enabled, App Check not set, billing alerts not set, rules not yet deployed; FlutterFire/`firebase_options.dart` intentionally not used. Not committed/pushed (owner commits when asked).

### 2026-12-18 — Phase 7: Firestore DBs, Auth, rules deployed and verified live (owner approved)
- Owner created Firestore databases in **both** projects: region **asia-south1**, production mode. Enabled **Email/Password** auth in both. Logged in the firebase CLI (`firebase login`, account ruhulamin122017@gmail.com); CLI installed globally (v16).
- Deployed `firestore.rules` + `firestore.indexes.json` to **staging** then (after verification + owner approval) **production**, via `firebase deploy --only firestore:rules,firestore:indexes --project <alias>`. Both compiled and released; 6 indexes live in each, matching `firestore.indexes.json`.
- **Live staging verification** (real DB, seeded via Admin SDK then torn down): 5 unauthorized paths denied (anon read admin_users / anon write / anon app_meta write / non-admin content write / non-admin read admin_users); 6 behaviour checks correct (public read published allowed, public read draft denied, admin create allowed, draft→review allowed, review→archived denied, immutable createdBy change denied). Staging left empty (0 docs, 0 auth users).
- **Live production verification** (read-only, nothing written): anon read admin_users denied, anon write denied; 6 indexes live.
- **Security fix:** the staging service-account key was downloaded into the repo tree (`android/app/src/staging/`) and its Firebase-generated name did not match `.gitignore`, so it was committable. Moved it out to `C:\Users\ruhul\.firebase-keys\amar-islam-staging-adminsdk.json` (never tracked/committed — no exposure) and hardened `.gitignore` with `**/*firebase-adminsdk*.json` and `**/*-adminsdk-*.json`. Key still valid (rotation optional); it is the value for the `FIREBASE_SERVICE_ACCOUNT_STAGING` GitHub secret.
- Still open (later, not blocking): GitHub Actions secrets (`GOOGLE_SERVICES_JSON_DEV_BASE64`, `FIREBASE_SERVICE_ACCOUNT_STAGING/PROD`) + `staging`/`production` Environments for CI-driven deploys; App Check (Play Integrity); budget alerts.

### 2026-12-16 — Phase 5: prayer times, Qibla, Hijri calendar, Ramadan (started by owner)
- Prayer times: screen, countdown, sunrise, monthly timetable, 12 methods, Hanafi/standard Asr, ±30 min per prayer, device location or one of 86 cities (own time zone), Dhaka until one is chosen. Permission is asked from a button, or on opening Qibla. `PrayerSchedule` is ready for Phase 10 reminders. Home uses it.
- D3 (default method): automatic by region (see below); Bangladesh stays Karachi with Hanafi Asr. Owner has not named an official local timetable.
- High latitudes use the angle-based rule (Umm al-Qura and Qatar keep the library rule).
- Qibla: city fallback, smoothing, aligned and turn left/right, low-accuracy and no-compass states, magnetic declination from Android.
- Hijri calendar: Umm al-Qura with ±2 day correction, month grid, 8 yearly dates with sources. The short event texts were written for this app and have no scholar review.
- Ramadan: Sehri/Iftar (labelled estimates), month timetable, fasted/missed/voluntary with notes, daily checklist, 13 reading items (Quran and HadeethEnc), approved on the Phase 4 owner decision. One report skipped (no Bangla).
- Owner question, not decided: update Hijri dates from Bangladesh's moon sighting announcements once Firebase exists (Phase 7 onwards).
- Not included: a Ramadan dua page (Iftar, Laylat al-Qadr duas); notifications (Phase 10).
- Fixed: the Home test clock mixed time zones and showed the wrong next prayer; six Home screenshots updated.
- New packages: `timezone`, `hijri`. Branch `phase-5-prayer-calendar`, committed and pushed on the owner's request.
- Later fix: prayer times threw an error above about 66° latitude (GPS location). Beyond 65° the times for 65° are now used, with a note. Installed on the phone with the change below.
- Automatic method (requested by owner): method and Asr rule follow the chosen city's time zone, or the phone's with the device location (`regional_method.dart`); a manual choice wins, "Automatic" restores it. Hanafi Asr for South Asia, standard elsewhere; unlisted regions use Muslim World League. The mapping is not checked against each country's official authority.
- Per-city minute adjustments and all 64 districts (requested by owner): corrections are stored under the nearest listed city (within 100 km, else "elsewhere"); searchable city picker. District names and coordinates from nuhil/bangladesh-geocode (MIT). 366 tests pass; installed on the phone.
- Checks: `dart format`, `flutter analyze` (0 issues), 363 tests pass; release installed, prayer settings shows automatic (Karachi) for Dinajpur. Prayer times agree with AlAdhan (6 cities, 4 dates) within 3 min, 5 min above 45° latitude; this is not an official timetable.
- Phone (Infinix X6885, release build, Bangla): Home, prayer times, calendar, Ramadan and its reading list, Qibla. Screenshots in `docs/phase5/screenshots/`.

### 2026-12-12 — Phase 4 closed; content published without scholar review (owner decision)
- The owner decided that Phase 4 is done and that scholar review is not needed as long as each page properly states its references.
- All 297 items are now `approved`, with the reviewer field reading "Owner decision 2026-12-12: published on the cited references, no scholar review". No person is named as reviewer. Release builds now include the content and no longer show the "Draft" notice.
- What still protects readers: every page lists its references (hadith number, grade and book, Quran verse, or Wikipedia revision), shows the source and licence line, and has a "Report a content issue" button. Guide pages say what they follow and label known differences.
- Plan deviation, recorded: the plan asked for reviewed content and approved status per item. This is now an owner-accepted risk. The step text, pronunciations and meanings written for this app (Salah, Wudu, Ghusl, Hajj, Zikir) were never checked by a scholar. A reviewer can still be added later by editing `content/` and running `tool/build_content.py --publish .`; a text change resets an item to pending.
- Tests: three tests that assumed release builds were empty now use a draft copy of the content (`contentAsDrafts`) to test the draft rules. 305 tests pass, analyze clean.
- Normal release build (no draft switch): 297 approved items bundled, each with a reference, none in the draft folder. Installed on the phone: Salah list and a page with differences and references, Zikir; no errors in logcat.

### 2026-12-12 — Phase 4: stories and food skipped (owner decision)
- The owner chose to skip the Stories and Food modules. They are not built and not planned for this phase.
- Everything else in the Phase 4 list is built. The phase is not marked complete: all content is still pending scholar review, and the emulator run and CI result are still open.

### 2026-12-12 — Phase 4, part 5: Zikir library; Home saying card removed (requested by owner)
- **Removed** the "Saying of the day" card from Home to keep the screen short. Daily Quotes stay in the Learn tab. Home goldens restored to the earlier version.
- **Zikir** (simple): 9 pages, each a short phrase or prayer with Arabic, pronunciation, meaning and references: SubhanAllah, Alhamdulillah, La ilaha illallah, Allahu Akbar, the four together, SubhanAllahi wa bihamdihi, La hawla wa la quwwata illa billah, Sayyidul Istighfar, Salawat. The Arabic is copied from the cited hadith by the build tool. Pending review.
- Pronunciation and meaning text was written for this app from the hadith; it needs scholar review.
- No counts or targets are shown: the sources give none for these phrases. The Digital Tasbih in the Learn tab is the counter.
- Checks: `dart format`, `flutter analyze` (0 issues), 304 tests pass.
- Phone (phone-only build with drafts, Bangla): Home without the card, Learn list, Zikir list, two item pages; no errors in logcat.

### 2026-12-12 — Phase 4, part 4: Manners and Daily Quotes (requested by owner)
- **Islamic Manners**: 16 sound hadiths in 7 sections (greeting, speech, eating, parents, the sick, sleep, dress and road).
- **Daily Quotes**: 9 short sound hadiths on character. Home shows a "Saying of the day" card (same all day, changes at midnight); it is absent when no saying is approved, so release builds show no card until review.
- All pending review. Source: HadeethEnc (republished unchanged, source and grade shown). Only sahih/hasan reports are kept.
- **Smaller than planned:** about 30 items, not hundreds, because the HadeethEnc site throttles downloads (about 2 files a minute) and the owner asked to cut it. The build script caps each section (`limit` in `tool/build_content.py`) and can be rerun with a higher cap later. Two auto-picked quotes (HadeethEnc 8914, 8945) were excluded as unsuitable for a daily card.
- Tests: Home goldens regenerated (the card now appears), navigation test checks the first Learn tile, new tests for the daily pick and the card. 301 tests pass, analyze clean.
- Phone (phone-only build with drafts, Bangla): Home card, opening it, Manners list, Daily Quotes list and item; no errors in logcat.

### 2026-12-11 — Phase 4, part 3: Hajj and Umrah (requested by owner)
- One guide, 22 pages: before you go, ihram, Umrah steps, Hajj day by day, cautions. All pending review.
- Based on Quran verses, HadeethEnc hadiths (mainly Jabir's account of the Farewell Hajj, 10622) and English Wikipedia. Page text and translations were written for this app. The Talbiyah and the words said at Safa are copied from the hadith Arabic by the build tool.
- It is **not** labelled Hanafi: no licensed source for the Hanafi list of fard and wajib was found, so that list is left out and the page says what the guide follows instead.
- Learn tab and the Home "Hajj and Umrah" tile open it.
- Checks: `dart format`, `flutter analyze` (0 issues), 288 tests pass in three runs. One earlier run failed the `surah_bn_light` screenshot test (Quran reader, not changed here); it passed in the next three runs, so that test is flaky.
- Phone (phone-only build with drafts, Bangla): list, Talbiyah, next, ihram prohibitions, Sa'i, a Quran verse step, Home tile; no errors in logcat.
- Gaps: no fard/wajib list, no penalty (dam/fidyah) rules, no maps or audio; some reference labels are English only.

### 2026-12-11 — Phase 4, part 2: Salah, Wudu, Ghusl (approved by owner)
- Salah (26 pages: conditions, rak'ahs per prayer, steps, mistakes), Wudu (11), Ghusl (9). Hanafi method shown on each page; known differences labelled. All pending review.
- Step text and meanings were **written for this app** from the references on each page (`tool/guides.json`). Arabic recitations are copied from the cited source by the build tool, which fails if the words are not there. Al-Fatihah comes from the bundled Quran.
- App: drawn prayer positions that animate once (still when reduced motion is on), "where scholars differ" box, learned checklist, previous/next. Learn tab and Home "Namaz" tile open them.
- Fixed: sharing a Quran dua printed the reference twice.
- Checks: `dart format`, `flutter analyze` (0 issues), 282 tests pass.
- Phone (main app, phone-only build with drafts): Salah list, steps with next/previous, four positions, new references, learned tick kept after restart, Wudu and Ghusl, no errors in logcat.
- Gaps: no audio (no licensed source found); the nafl rak'ahs are not listed (the source table omits them); no Bangla reference label for HadeethEnc 10032 and 10874.
- The owner asked to see drafts in the main app on their phone. That is a temporary local build (drafts switched on, then reverted); the repository still hides drafts in release builds.

### 2026-12-16 — Phase 6, Module 2 removed and Module 3: Arabic-letter game (owner's instructions)
- Owner decided to drop the Zakat calculator: removed the Home tile and its strings; a dormant `/zakat` link is gone (the missing-route test now points at a generic path). No Zakat screen was ever built.
- Module 3 (narrowed to the alphabet by the owner): a 28-letter learning screen and a tap-only multiple-choice quiz (letter -> name and name -> letter). Points, a per-letter Leitner box (weak letters return first), a mastered count, and a once-a-day challenge; all in `progressBox` via `GamesStore`. Reached from the Learn tab.
- Letter glyphs and transliterations are the Arabic alphabet (fact, not revealed text); Bangla names written for this app. Source noted in the content register.
- No drag or trace is required anywhere; every answer is a tap (accessibility).
- Checks: `dart format`, `flutter analyze` (0 issues), 396 tests pass (+21); release installed, verified on the phone (grid, practice quiz, scoring, Next).

### 2026-12-16 — Phase 6, Module 1: Digital Tasbih (approved by owner, incremental plan)
- Reworked Tasbih from `SharedPreferences` to Hive (`progressBox`) via a new `TasbihStore`, keeping the project's storage rules; `TasbihController` registered in bindings (lazy, fenix).
- Added: 33/99/100/custom targets, a progress ring, undo (crosses a finished lap), reset confirmation, a daily goal, today's lap history, and an unfinished session restored after restart.
- Zikir phrases are chosen from the Phase 4 `zikir` content (Arabic + translation); no new content, no sound (owner decision).
- Fixed: the ring's centre overflowed by 43 px at 2× text — wrapped in `FittedBox`.
- Checks: `dart format`, `flutter analyze` (0 issues), 375 tests pass (+14 Tasbih); release installed, verified on the phone (count, ring, phrase picker, undo, presets, goal).
- Scope held: only the Tasbih feature changed; Zakat and Quran games are the next modules.

### 2026-12-11 — Phase 4, part 1: phone test before commit (owner asked to test, commit and push)
- Fixed: in Arabic, the 99 Names list showed each name twice.
- Fixed: the item page did not leave room for the system navigation bar at the bottom.
- Checks: `dart format`, `flutter analyze` (0 issues), 263 tests pass; prod release build contains no pending items.
- Phone, dev build: Duas list, categories, search, saved items; Quran and hadith duas; translation toggle; share sheet; reference link; report draft (subject and body); Kalimas; 99 Names; Home tiles; Bangla and Arabic (right to left); all three modules offline after a restart, saved item kept.
- Phone, release build (upgrade install): all three modules show "waiting for review"; Quran reading data kept; no errors in logcat.
- Not run: emulator, TalkBack, large system font on the phone (covered by tests only).
- Screenshots in `docs/phase4/screenshots/`.

### 2026-12-11 — Phase 4, part 1: content framework, Duas, Kalimas, 99 Names (approved by owner)
- Owner's decisions: Salah methodology (D2) is **Hanafi**; **no reviewer yet**, so all content is "pending", visible in dev/staging and absent from release builds; content comes from open sources; framework and Duas first.
- Content: 90 duas (16 from the Quran, 74 from HadeethEnc.com, sahih or hasan only, incl. morning/evening, food, sleep, travel), Six Kalimas and 99 Names (Wikipedia, CC BY-SA 4.0). Built by `tool/build_content.py`.
- Gaps, left blank and not filled in by hand: Kalima 3 and 4 have no Bangla meaning (the Bangla Wikipedia text does not match the Arabic); name 84 has no English meaning; 4 HadeethEnc entries skipped for lack of a translation.
- App: list with search, categories and saved items; item page with references, grade, source, share, text controls and "Report a content issue". Learn tab and the Home "Dua & Azkar" and "99 Names" tiles open them.
- Checks: `flutter analyze` 0 issues, 261 tests pass (includes content validation, which CI runs); prod APK checked to contain no pending items.
- Phone testing: see the entry above.
- Not yet built: Salah, Wudu and Ghusl, Hajj and Umrah, manners, daily quotes, stories, food, Zikir phrase library.
- Needed from owner: a reviewer; an email address for content reports (`AppInfo.contentReportEmail` is empty).

### 2026-12-11 — Phase 3: full check before commit (owner asked to test, commit and push)
- Fixed: when a verse could not load (offline), the player silently skipped to a later verse. It now stays, closes and shows an error. `just_audio` 0.9.46 → 0.10.6, which no longer skips by itself.
- Fixed: leaving a surah while audio was still loading could show a false error.
- Fixed: clearing the search box during the first search left the spinner running.
- Fixed: references typed in Bangla or Arabic digits (`২:২৫৫`) found nothing.
- Checks: `dart format`, `flutter analyze` (0 issues), 233 tests pass; prod release build.
- Phone: surah search by name and number; reading controls (size, spacing, translation off, restored); seek, previous, next, surah repeat; background play with pause, play, next, previous and stop from system controls; uncached verse offline shows the error and cached verse plays; daily goal set, kept after restart, removed.

### 2026-12-11 — Phase 3: Quran reader and audio (approved by owner)
- Full Quran offline: Arabic from Tanzil (Uthmani 1.1, CC BY 3.0), Bangla (Rowwad Center 1.1.4) and English (Saheeh International 1.1.2) from QuranEnc, copied unchanged with footnotes. One file per surah in `assets/quran/`, built by `tool/build_quran_data.py`. Old `assets/json/quran.json` deleted. Owner chose these sources.
- Reader: translation toggles, Juz list and dividers, go to ayah, Arabic size, line spacing, footnotes, resume, bookmarks, favourite surahs, reading progress, optional daily goal.
- Search: surah names, `2:255` references, Arabic with or without diacritics, Bangla and English text.
- Audio: play, pause, seek, previous, next, repeat ayah or surah, speed, current-ayah highlight, background playback with media notification. New packages: `just_audio_background`, `audio_session`, `scrollable_positioned_list`.
- Recitation cache is user-controlled (owner's choice): on by default, 100/200/500 MB limit, oldest removed first, delete button.
- Share or copy an ayah as plain text with reference and sources. "Quran sources" screen under Settings → About.
- Android: foreground-service and wake-lock permissions, audio service, cleartext traffic allowed for `127.0.0.1` only (the caching proxy).
- Fixed while testing: leaving a surah within 2 seconds of scrolling lost the position; putting the app away overwrote "Mark as last read".
- Checks: `dart format`, `flutter analyze` (0 issues), 232 tests pass; prod release build passes.
- Phone (Infinix X6885, upgrade install): last read kept; long surah; position restored after force stop; audio in background with notification and remote pause; next, repeat ayah, speed, rotation; leaving the surah stops audio; text and cached audio in airplane mode; bookmark and favourite kept across restart; Juz; reference and English search; share sheet; sources and cache delete. No errors in logcat. Screenshots in `docs/phase3/screenshots/`.
- Not done: emulator run, CI, phone-call interruption, headphone unplug, frame-timing measurement, TalkBack by hand. Arabic search, seek, previous, surah repeat, reading controls and daily goal were checked by tests only or not exercised by hand.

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
