// Firestore security-rules tests for Amar Islam (Phase 7).
// Runs only against the Firebase Emulator Suite (launched by `npm test`).
//
// Covers the Phase 7 "definition of done":
//   - public read of published content passes
//   - public read of draft denied
//   - public write denied
//   - admin write allowed
//   - invalid status transition denied
//   - immutable-field change denied
//   - unauthenticated access to admin_users denied

import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  Timestamp,
  serverTimestamp,
  collection,
  getDocs,
  query,
  where,
  orderBy,
  documentId,
  limit,
} from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rules = readFileSync(join(here, '..', 'firestore.rules'), 'utf8');

const ADMIN_UID = 'admin-1';
const USER_UID = 'user-1';

let env;

// A well-formed published content document authored by the admin.
function publishedDoc(uid = ADMIN_UID, overrides = {}) {
  return {
    status: 'published',
    source: 'HadeethEnc',
    contentVersion: 1,
    createdBy: uid,
    updatedBy: uid,
    createdAt: Timestamp.fromDate(new Date('2026-01-01T00:00:00Z')),
    updatedAt: Timestamp.fromDate(new Date('2026-01-01T00:00:00Z')),
    title: 'Test hadith',
    ...overrides,
  };
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'amarislam-test',
    firestore: { rules },
  });
});

after(async () => {
  if (env) await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  // Seed an active admin and some content with rules bypassed.
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'admin_users', ADMIN_UID), {
      role: 'admin',
      active: true,
    });
    await setDoc(doc(db, 'hadiths', 'published-1'), publishedDoc());
    await setDoc(doc(db, 'hadiths', 'draft-1'), publishedDoc(ADMIN_UID, { status: 'draft' }));
  });
});

test('public read of published content passes', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertSucceeds(getDoc(doc(db, 'hadiths', 'published-1')));
});

test('public read of draft content is denied', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'hadiths', 'draft-1')));
});

test('public write is denied', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(setDoc(doc(db, 'hadiths', 'new-1'), publishedDoc(USER_UID)));
});

test('a signed-in non-admin cannot write content', async () => {
  const db = env.authenticatedContext(USER_UID).firestore();
  await assertFails(setDoc(doc(db, 'hadiths', 'new-2'), publishedDoc(USER_UID)));
});

test('admin write (create) is allowed with server-stamped audit fields', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertSucceeds(
    setDoc(doc(db, 'hadiths', 'created-1'), {
      status: 'draft',
      source: 'HadeethEnc',
      contentVersion: 1,
      createdBy: ADMIN_UID,
      updatedBy: ADMIN_UID,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
      title: 'New draft',
    }),
  );
});

test('admin cannot create a document already archived', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertFails(
    setDoc(doc(db, 'hadiths', 'created-bad'), {
      status: 'archived',
      source: 'HadeethEnc',
      contentVersion: 1,
      createdBy: ADMIN_UID,
      updatedBy: ADMIN_UID,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
      title: 'Bad',
    }),
  );
});

test('admin create with forged author is denied', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertFails(
    setDoc(doc(db, 'hadiths', 'created-forge'), {
      status: 'draft',
      source: 'HadeethEnc',
      contentVersion: 1,
      createdBy: 'someone-else',
      updatedBy: ADMIN_UID,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
      title: 'Forged',
    }),
  );
});

test('valid status transition (published -> archived) is allowed', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertSucceeds(
    updateDoc(doc(db, 'hadiths', 'published-1'), {
      status: 'archived',
      updatedBy: ADMIN_UID,
      updatedAt: serverTimestamp(),
    }),
  );
});

test('invalid status transition (draft -> published) is denied', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertFails(
    updateDoc(doc(db, 'hadiths', 'draft-1'), {
      status: 'published',
      updatedBy: ADMIN_UID,
      updatedAt: serverTimestamp(),
    }),
  );
});

test('changing an immutable field (createdBy) is denied', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertFails(
    updateDoc(doc(db, 'hadiths', 'published-1'), {
      createdBy: 'tampered',
      updatedBy: ADMIN_UID,
      updatedAt: serverTimestamp(),
    }),
  );
});

test('unauthenticated access to admin_users is denied', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'admin_users', ADMIN_UID)));
});

test('a signed-in user cannot read admin_users', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertFails(getDoc(doc(db, 'admin_users', ADMIN_UID)));
});

test('app_meta is publicly readable but not publicly writable', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'app_meta', 'content_versions'), {
      hadiths: 1,
    });
  });
  const pub = env.unauthenticatedContext().firestore();
  await assertSucceeds(getDoc(doc(pub, 'app_meta', 'content_versions')));
  await assertFails(
    setDoc(doc(pub, 'app_meta', 'content_versions'), { hadiths: 2 }),
  );
});

test('a user can read and write only their own user_progress', async () => {
  const ownDb = env.authenticatedContext(USER_UID).firestore();
  await assertSucceeds(
    setDoc(doc(ownDb, 'user_progress', USER_UID), { lastRead: '2:255' }),
  );
  await assertSucceeds(getDoc(doc(ownDb, 'user_progress', USER_UID)));

  const otherDb = env.authenticatedContext('intruder').firestore();
  await assertFails(getDoc(doc(otherDb, 'user_progress', USER_UID)));
});

// The exact query shapes the app's sync uses.
const publishedQuery = (db) =>
  query(
    collection(db, 'hadiths'),
    where('status', '==', 'published'),
    orderBy('updatedAt'),
    orderBy(documentId()),
    limit(25),
  );
const removalsQuery = (db) =>
  query(
    collection(db, 'removals'),
    where('module', '==', 'hadiths'),
    orderBy('removedAt'),
    orderBy(documentId()),
    limit(25),
  );
const removal = () => ({
  module: 'hadiths',
  docId: 'old-1',
  removedAt: serverTimestamp(),
});

test('the public can run the sync queries', async () => {
  const db = env.unauthenticatedContext().firestore();
  const published = await assertSucceeds(getDocs(publishedQuery(db)));
  assert.deepEqual(published.docs.map((d) => d.id), ['published-1']);
  await assertSucceeds(getDocs(removalsQuery(db)));
});

test('a content query without the published filter is denied', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDocs(collection(db, 'hadiths')));
});

test('only an admin can add to the removal list', async () => {
  const pub = env.unauthenticatedContext().firestore();
  await assertFails(setDoc(doc(pub, 'removals', 'hadiths_old-1'), removal()));
  const user = env.authenticatedContext(USER_UID).firestore();
  await assertFails(setDoc(doc(user, 'removals', 'hadiths_old-1'), removal()));
  const admin = env.authenticatedContext(ADMIN_UID).firestore();
  await assertSucceeds(
    setDoc(doc(admin, 'removals', 'hadiths_old-1'), removal()),
  );
});

test('a removal entry cannot carry content or a mismatched id', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  await assertFails(
    setDoc(doc(db, 'removals', 'hadiths_old-1'), { ...removal(), title: 'x' }),
  );
  await assertFails(setDoc(doc(db, 'removals', 'other'), removal()));
});

test('a hadith cannot be published without grade and references', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  const doc_ = (extra) => ({
    ...publishedDoc(),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  });
  await assertFails(setDoc(doc(db, 'hadiths', 'bare'), doc_({})));
  await assertSucceeds(
    setDoc(
      doc(db, 'hadiths', 'full'),
      doc_({ grade: { en: 'Sahih' }, references: [{ url: 'u' }] }),
    ),
  );
});

test('the public can ask for a day, but not read its draft', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(
      doc(db, 'daily_content', '20260102'),
      publishedDoc(ADMIN_UID, { status: 'draft' }),
    );
  });
  const db = env.unauthenticatedContext().firestore();
  const missing = await assertSucceeds(
    getDoc(doc(db, 'daily_content', '20260101')),
  );
  assert.equal(missing.exists(), false);
  await assertFails(getDoc(doc(db, 'daily_content', '20260102')));
});

test('a day cannot be published without a hadith id', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  const day = (extra) => ({
    ...publishedDoc(),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  });
  await assertFails(setDoc(doc(db, 'daily_content', '20260103'), day({})));
  await assertSucceeds(
    setDoc(doc(db, 'daily_content', '20260103'), day({ hadithId: 'h-1' })),
  );
});

test('a question cannot be published without its parts', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  const q = (extra) => ({
    ...publishedDoc(),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  });
  await assertFails(setDoc(doc(db, 'quizzes', 'bare'), q({})));
  await assertSucceeds(
    setDoc(
      doc(db, 'quizzes', 'full'),
      q({ hadithId: 'h', question: {}, choices: {}, answer: 0 }),
    ),
  );
});

test('a video cannot be published without a playable id', async () => {
  const db = env.authenticatedContext(ADMIN_UID).firestore();
  const v = (extra) => ({
    ...publishedDoc(),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    title: { en: 'Title' },
    category: 'quran',
    ...extra,
  });
  await assertFails(setDoc(doc(db, 'videos', 'bare'), v({})));
  await assertFails(
    setDoc(doc(db, 'videos', 'url'), v({ youtubeId: 'https://youtu.be/x' })),
  );
  await assertSucceeds(
    setDoc(doc(db, 'videos', 'full'), v({ youtubeId: 'abcdefghij_' })),
  );
});
