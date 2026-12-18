// Migra a coleção antiga `circles` para `groups` (decisão D4 do plano).
// Copia cada documento e suas subcoleções (members, history, places,
// placeAlerts, events), renomeando o campo `circleId` para `groupId`.
// Idempotente (mesmos IDs, `set` simples) e em lotes. Por padrão é dry-run.
//   node functions/migrations/rename_circles_to_groups.js [--apply] [--delete-source]
// A origem só é apagada com --delete-source E após conferir as contagens.
const {initializeApp} = require('firebase-admin/app');
const {getFirestore, FieldPath} = require('firebase-admin/firestore');

const BATCH = 400;
const apply = process.argv.includes('--apply');
const deleteSource = process.argv.includes('--delete-source');

function convert(data) {
  const out = {...data};
  if ('circleId' in out) {
    out.groupId = out.circleId;
    delete out.circleId;
  }
  return out;
}

// Copia recursivamente e devolve quantos documentos foram (ou seriam) copiados.
async function copyTree(srcRef, dstRef) {
  let count = 1;
  const snap = await srcRef.get();
  if (apply) await dstRef.set(convert(snap.data()), {merge: false});
  for (const sub of await srcRef.listCollections()) {
    let query = sub.orderBy(FieldPath.documentId()).limit(BATCH);
    for (;;) {
      const page = await query.get();
      if (page.empty) break;
      for (const doc of page.docs) {
        count += await copyTree(doc.ref, dstRef.collection(sub.id).doc(doc.id));
      }
      query = sub.orderBy(FieldPath.documentId())
        .startAfter(page.docs[page.docs.length - 1].id).limit(BATCH);
    }
  }
  return count;
}

async function countTree(ref) {
  let n = 1;
  for (const sub of await ref.listCollections()) {
    for (const doc of (await sub.get()).docs) n += await countTree(doc.ref);
  }
  return n;
}

async function main() {
  initializeApp();
  const db = getFirestore();
  const groups = await db.collection('circles').get();
  let total = 0;
  for (const doc of groups.docs) {
    const copied = await copyTree(doc.ref, db.collection('groups').doc(doc.id));
    total += copied;
    if (apply && deleteSource) {
      const dstCount = await countTree(db.collection('groups').doc(doc.id));
      if (dstCount !== copied) {
        console.error(`Contagem divergente em ${doc.id} (${copied} x ${dstCount}); origem mantida.`);
        continue;
      }
      await db.recursiveDelete(doc.ref);
    }
  }
  console.log(`${apply ? 'Copiados' : 'Seriam copiados'} ${total} documentos de ${groups.size} grupos.`);
  if (!apply) console.log('Dry-run. Use --apply (e --delete-source) para executar.');
}

main().catch((e) => { console.error(e); process.exit(1); });
