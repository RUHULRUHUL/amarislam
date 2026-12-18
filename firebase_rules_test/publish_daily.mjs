// Picks a published hadith for each coming day in the STAGING project.
//
//   node publish_daily.mjs <staging service-account key.json> <yyyy-mm-dd> <days>
//
// Days that already have a document are left alone.
import { readFileSync } from 'node:fs';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const [keyFile, start, count] = process.argv.slice(2);
const days = Number(count);
const first = new Date(`${start}T00:00:00Z`);
if (!keyFile || Number.isNaN(first.getTime()) || !(days >= 1 && days <= 60)) {
  throw new Error('usage: <key.json> <yyyy-mm-dd> <1-60>');
}
const key = JSON.parse(readFileSync(keyFile, 'utf8'));
if (key.project_id !== 'amar-islam-staging') throw new Error('staging only');

const db = getFirestore(initializeApp({ credential: cert(key) }));
const hadiths = await db.collection('hadiths').where('status', '==', 'published').get();
const ids = hadiths.docs.map((d) => d.id).sort();
if (!ids.length) throw new Error('publish hadiths first');

const batch = db.batch();
let added = 0;
for (let i = 0; i < days; i++) {
  const date = new Date(first.getTime() + i * 86400000);
  const ref = db.doc(`daily_content/${date.toISOString().slice(0, 10).replaceAll('-', '')}`);
  if ((await ref.get()).exists) continue;
  batch.set(ref, {
    hadithId: ids[i % ids.length],
    status: 'published',
    source: 'hadeethenc',
    contentVersion: 1,
    createdBy: 'publish-script',
    updatedBy: 'publish-script',
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  });
  added++;
}
await batch.commit();
console.log(`added ${added} days to ${key.project_id}`);
process.exit(0);
