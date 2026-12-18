// Publishes hadiths from tool/build_hadiths.py to the STAGING project.
//
//   node publish_hadiths.mjs <hadiths.json> <staging service-account key.json>
//
// Documents and the module version are written in one batch with server
// timestamps, so phones never see a version without its data.
import { readFileSync } from 'node:fs';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const [file, keyFile] = process.argv.slice(2);
if (!file || !keyFile) throw new Error('usage: <hadiths.json> <key.json>');
const key = JSON.parse(readFileSync(keyFile, 'utf8'));
if (key.project_id !== 'amar-islam-staging') throw new Error('staging only');

const db = getFirestore(initializeApp({ credential: cert(key) }));
const items = JSON.parse(readFileSync(file, 'utf8'));
if (!items.length || items.length > 400) throw new Error('1 to 400 items');

const batch = db.batch();
for (const { id, ...item } of items) {
  const ref = db.doc(`hadiths/${id}`);
  const old = await ref.get();
  batch.set(ref, {
    ...item,
    status: 'published',
    createdBy: old.get('createdBy') ?? 'publish-script',
    createdAt: old.get('createdAt') ?? FieldValue.serverTimestamp(),
    updatedBy: 'publish-script',
    updatedAt: FieldValue.serverTimestamp(),
  });
  batch.delete(db.doc(`removals/hadiths_${id}`));
}
batch.set(
  db.doc('app_meta/content_versions'),
  { hadiths: FieldValue.increment(1) },
  { merge: true },
);
await batch.commit();
console.log(`published ${items.length} hadiths to ${key.project_id}`);
process.exit(0);
