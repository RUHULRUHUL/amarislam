# Phase 7 — Firebase project and security

This is the owner's checklist for the authenticated console work, plus how the
repo side fits together. Every step marked **[console]** you do yourself in your
already-open browser, signed in with the intended Google account. Nothing here
puts a secret in the repository.

## Decisions on record

- **D5 — Firestore region: `asia-south1` (Mumbai).** Lowest latency for a
  Bangladesh audience. **This cannot be changed after the database is created.**
- **D4 — Admin tooling for MVP: documented console editing.** No web admin is
  built for v1.0; editors change content directly in the Firebase console
  following the procedure below. (Console writes use the Admin SDK and bypass the
  security rules, so the rules protect public clients, not editors.)
- **Two projects:** separate `staging` and `production` so tests and trials never
  touch production data.

## What is already in the repo (done)

- `firestore.rules` — security rules (public read of published only; validated
  admin writes; `admin_users` sealed; private `user_progress`).
- `firestore.indexes.json` — composite indexes for the real published-content
  queries.
- `firebase.json`, `.firebaserc` — config and the `staging` / `production`
  aliases (project IDs are placeholders — see step 1).
- `firebase_rules_test/` — the Emulator-Suite rules test suite (14 tests, all
  passing). Runs in CI (`firestore-rules` job) and locally with `npm test`.
- `.github/workflows/firebase-deploy.yml` — deploys rules + indexes to staging
  automatically, to production only by a gated manual run.

## Console steps (owner)

### 1. Create the two projects **[console]**
1. <https://console.firebase.google.com> → **Add project**.
2. Create **`amarislam-staging`** and **`amarislam-prod`** (Analytics optional).
3. If the real project IDs differ from these names, update `.firebaserc` to match.

### 2. Add the Android app(s) **[console]**
- Add an Android app in **each** project with the exact package name
  **`com.bugbd.amarislam.amarislam`**.
- Add your debug + release SHA-1/SHA-256 (needed for App Check / Play Integrity).
- Download each `google-services.json` into `android/app/`. **It is gitignored on
  purpose** — keep the staging and prod files out of the same build. (We have one
  applicationId across flavors today; if you later split IDs per flavor, place
  the file under `android/app/src/<flavor>/`.)

### 3. Wire Flutter to Firebase (repo — DONE)
Both projects registered the Android app under the **same** base package name
`com.bugbd.amarislam.amarislam`, so the integration uses the **native per-flavor
`google-services.json`** rather than a generated `firebase_options.dart` (a
single options file cannot point at two projects). Done in the repo:

- `android/app/src/dev/google-services.json` → `amar-islam-staging`
- `android/app/src/staging/google-services.json` → `amar-islam-staging`
- `android/app/src/prod/google-services.json` → `amar-islam-production`
- Google Services Gradle plugin applied (`settings.gradle.kts` + `app/build.gradle.kts`).
- `firebase_core` / `cloud_firestore` / `firebase_auth` added; `minSdk` raised to 23.
- `Firebase.initializeApp()` called in `main.dart` via `FirebaseService` (best
  effort — the app still opens offline if Firebase is unavailable).

**applicationId note:** the `dev` and `staging` flavors previously added `.dev` /
`.staging` suffixes. They were removed so the build's applicationId matches the
Firebase app you registered. **`prod` is unchanged** (`com.bugbd.amarislam.amarislam`
— the real Play Store id). Builds are told apart by their app label, not id, so
dev/staging/prod no longer install side by side on one device.

Verified: `assembleStagingDebug` bakes in `project_id amar-islam-staging`;
`assembleProdDebug` bakes in `project_id amar-islam-production`.

**One CI secret you must add:** `google-services.json` is gitignored, so CI's
dev-flavor build needs it supplied. In GitHub → Settings → Secrets and variables
→ Actions, add **`GOOGLE_SERVICES_JSON_DEV_BASE64`** = the base64 of
`android/app/src/dev/google-services.json`. (This file points at the *staging*
project, so it is safe to store as a secret.)

### 4. Firestore database **[console]**
- **Build → Firestore Database → Create database → Production mode** (never test
  mode).
- Region: **`asia-south1`** in both projects.

### 5. Authentication **[console]**
- Enable **only** the provider you will use for admin/editor sign-in (e.g. Email
  link or Google). Public app users do not sign in for v1.0.

### 6. Cloud Messaging **[console]**
- Confirm the FCM API is enabled. Android 13+ notification permission and token
  handling are implemented and tested in **Phase 10** — nothing to build now.

### 7. App Check with Play Integrity **[console]**
- Register the Android app for **Play Integrity** and enable App Check in
  **monitoring mode** first. Review metrics against real traffic for a while,
  then switch to **enforce** before launch.

### 8. Billing alerts **[console]**
- Set a budget and alert thresholds (e.g. 50 / 90 / 100%) on the production
  project. Re-check Firebase pricing and quotas again just before launch.

### 9. Deploy the rules (repo → cloud)
- Seed the GitHub secrets (step below), then either push a rules change to
  `master` (auto-deploys to staging) or run the **Deploy Firestore rules and
  indexes** workflow manually and pick `production` (gated by approval).

## Secrets handling

- **In the repo:** nothing privileged. `google-services.json` and any
  service-account JSON are gitignored.
- **CI / deploy:** store service-account JSON only in GitHub Actions secrets:
  - `FIREBASE_SERVICE_ACCOUNT_STAGING`
  - `FIREBASE_SERVICE_ACCOUNT_PROD`
  Grant each account only the roles it needs to deploy rules/indexes (e.g.
  *Firebase Rules Admin* + *Cloud Datastore Index Admin*), not Owner.
- In GitHub → Settings → Environments, create **`staging`** and **`production`**
  and set **production to require a reviewer** (this is what makes prod deploys
  manual-approval).
- The Admin SDK key never ships in the APK. Console editing uses your signed-in
  browser session, not a key file.

## Admin content editing (D4) — the procedure for editors

Editors change content directly in the Firebase console. Every content document
must carry the audit envelope the rules expect:

| Field | Type | Meaning |
|---|---|---|
| `status` | string | `draft` → `review` → `published`; or `review` → `rejected` → `draft`; `published` → `archived` → `draft`. Public clients see `published` only. |
| `source` | string | Citation / origin (e.g. `HadeethEnc`, `Quran`, `Wikipedia`). |
| `contentVersion` | int | Bumped on every published change (drives Phase 8 sync). |
| `createdBy` / `createdAt` | string / timestamp | Set once, **never changed**. |
| `updatedBy` / `updatedAt` | string / timestamp | Set on every edit. |
| `reviewer` | string | Who approved, or the owner-decision note. |

Rules enforce the legal `status` transitions and the immutable fields **for app
clients**. In the console you have Admin rights and can override, so follow the
transitions by hand to keep the data honest.

### Publishing and unpublishing (from Phase 9)

The app downloads only documents whose `updatedAt` is newer than what it has, so
`updatedAt` must be set to the current time on every publish or edit. A document
without `updatedAt` is never downloaded.

**Publish or update** a document:
1. Save the document with `status` = `published` and `updatedAt` = now.
2. **Then, last,** raise that module's number in `app_meta/content_versions`
   (field named after the collection, for example `hadiths`) by 1.

**Unpublish** (archive or delete) a document:
1. Set its `status` to `archived` (or delete it).
2. Add a document in `removals` with id `<collection>_<documentId>` and exactly
   these fields: `module` (string, the collection), `docId` (string),
   `removedAt` (timestamp, now). If it already exists, set `removedAt` to now.
3. **Then, last,** raise the module's number by 1.

Skipping step 2 leaves the old text on phones that already downloaded it.

### Today's hadith

Add a document to `daily_content` whose id is the date as `yyyyMMdd`
(for example `20261220`), with the audit fields above, `status` = `published`
and `hadithId` = the id of a published document in `hadiths`. A phone reads it
once that day; a later change the same day is not picked up. With no document,
the app shows its cached hadiths in turn. No version bump is needed.

### Videos

Document fields in `videos`, besides the audit fields: `youtubeId` (the 11
characters after `v=`), `title`, `description` and `categoryTitle` (maps with
`en`, `bn`, `ar`), `category` (short id), `channel`, `language` (`bn`, `en` or
`ar`), `order` (int), `reviewStatus`, and optionally `series` and `seriesTitle`.

Before publishing, check that YouTube allows embedding: open
`https://www.youtube.com/oembed?format=json&url=https://www.youtube.com/watch?v=<id>`.
An error means it is private, removed or cannot be embedded.

## Running the rules tests locally

```
cd firebase_rules_test
npm install        # once
npm test           # launches the Firestore emulator and runs the tests
```
Requires Node and a JDK (for the emulator). Never point the suite at a real
project — it uses the emulator and project id `amarislam-test`.

## Definition of done (Phase 7)

- [x] Firebase initialises in every flavor (native per-flavor config; staging and
      prod debug builds verified to embed their own project).
- [x] Public reads limited to published; public writes denied — proven by tests.
- [x] Admin write authorized and validated — proven by tests.
- [x] Rules + indexes + config in version control; CI runs the rules tests.
- [x] Deploy workflow: staging auto, production manual approval.
- [ ] Budget alerts active (step 8).
- [x] No privileged secret in the repo or APK.
