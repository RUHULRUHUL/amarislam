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
    firestore: { rules, host: '127.0.0.1', port: 8080 },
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
