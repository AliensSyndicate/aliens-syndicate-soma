// Remove os dados do antigo Feed/Rastro (comentários, Rastros e arquivos de vídeo).
// Idempotente e em lotes. Por padrão apenas conta (dry-run); passe --apply para apagar.
//   STORAGE_BUCKET=<bucket> node functions/migrations/cleanup_social.js [--apply]
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getStorage} = require('firebase-admin/storage');

const BATCH = 400;
const apply = process.argv.includes('--apply');

async function deleteGroup(db, name) {
  let total = 0;
  for (;;) {
    const snap = await db.collectionGroup(name).limit(BATCH).get();
    if (snap.empty) break;
    total += snap.size;
    if (!apply) break; // dry-run: só amostra o primeiro lote
    const batch = db.batch();
    snap.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
  return total;
}

async function main() {
  initializeApp({storageBucket: process.env.STORAGE_BUCKET});
  const db = getFirestore();
  for (const name of ['comments', 'rastros']) {
    const n = await deleteGroup(db, name);
    console.log(`${name}: ${apply ? 'apagados' : 'encontrados (amostra)'} ${n}`);
  }
  if (apply) {
    await getStorage().bucket().deleteFiles({prefix: 'rastros/'});
    console.log('Arquivos rastros/ apagados do Storage.');
  } else {
    console.log('Dry-run: nada foi apagado. Use --apply.');
  }
}

main().catch((e) => { console.error(e); process.exit(1); });
