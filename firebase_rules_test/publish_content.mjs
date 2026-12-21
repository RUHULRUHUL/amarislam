// Publishes a content file to the STAGING project: hadiths from
// tool/build_hadiths.py, tool/quiz_questions.json with `quizzes`, or a video
// list with `videos`. A video YouTube will not embed stops the whole run.
//
//   node publish_content.mjs <file.json> <staging key.json> [collection]
//
// Documents and the module version are written in one batch with server
// timestamps, so phones never see a version without its data.
import { readFileSync } from 'node:fs';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const [file, keyFile, module = 'hadiths'] = process.argv.slice(2);
if (!['hadiths', 'quizzes', 'videos'].includes(module)) throw new Error('unknown collection');
if (!file || !keyFile) throw new Error('usage: <items.json> <key.json> [hadiths|quizzes|videos]');
const key = JSON.parse(readFileSync(keyFile, 'utf8'));
if (key.project_id !== 'amar-islam-staging') throw new Error('staging only');

const db = getFirestore(initializeApp({ credential: cert(key) }));
const items = JSON.parse(readFileSync(file, 'utf8'));
if (!items.length || items.length > 400) throw new Error('1 to 400 items');

// oEmbed answers with an error for private, removed or non-embeddable videos.
if (module === 'videos') {
  const bad = [];
  for (const { id, youtubeId } of items) {
    const url = encodeURIComponent(`https://www.youtube.com/watch?v=${youtubeId}`);
    const res = await fetch(`https://www.youtube.com/oembed?format=json&url=${url}`);
    if (!res.ok) bad.push(`${id} (${youtubeId}): HTTP ${res.status}`);
  }
  if (bad.length) throw new Error(`not embeddable:\n${bad.join('\n')}`);
}

const batch = db.batch();
for (const { id, ...item } of items) {
  const ref = db.doc(`${module}/${id}`);
  const old = await ref.get();
  batch.set(ref, {
    ...item,
    status: 'published',
    createdBy: old.get('createdBy') ?? 'publish-script',
    createdAt: old.get('createdAt') ?? FieldValue.serverTimestamp(),
    updatedBy: 'publish-script',
    updatedAt: FieldValue.serverTimestamp(),
  });
  batch.delete(db.doc(`removals/${module}_${id}`));
}
batch.set(
  db.doc('app_meta/content_versions'),
  { [module]: FieldValue.increment(1) },
  { merge: true },
);
await batch.commit();
console.log(`published ${items.length} ${module} to ${key.project_id}`);
process.exit(0);
