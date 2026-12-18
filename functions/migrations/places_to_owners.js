// Converte os locais de grupo (modelo antigo: groups/{gid}/places) para o modelo
// por usuário: users/{dono}/places/{id} (privado por padrão) + cópia compartilhada
// em groups/{gid}/placeShares/{id}. Para não mudar o que os grupos já veem, o dono
// de cada local passa a compartilhá-lo com o grupo em que ele estava.
//
// Idempotente. Dry-run por padrão (apenas conta); --apply grava; --delete-source
// apaga os documentos antigos depois de gravar (só com --apply).
//   node functions/migrations/places_to_owners.js [--apply] [--delete-source]
// O dono é `createdBy`; locais antigos sem criador ficam com o `ownerId` do grupo.
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');

const apply = process.argv.includes('--apply');
const deleteSource = apply && process.argv.includes('--delete-source');

/** Função pura (testável): como um local antigo vira dono + cópia. */
function convert(place, groupId, groupOwnerId) {
  const owner = place.createdBy || groupOwnerId;
  const base = {...place, createdBy: owner};
  return {
    owner,
    master: {...base, groupId: '', sharedGroupIds: [groupId]},
    share: {...base, groupId, sharedGroupIds: []},
  };
}

async function main() {
  initializeApp();
  const db = getFirestore();
  const groupOwners = new Map();
  let seen = 0;
  const masters = new Map(); // `${owner}/${id}` -> master

  const snap = await db.collectionGroup('places').get();
  for (const doc of snap.docs) {
    const parts = doc.ref.path.split('/');
    if (parts[0] !== 'groups' || parts.length !== 4) continue; // ignora users/*/places
    const groupId = parts[1];
    if (!groupOwners.has(groupId)) {
      const g = await db.doc(`groups/${groupId}`).get();
      groupOwners.set(groupId, g.exists ? g.data().ownerId : '');
    }
    const {owner, master, share} = convert(doc.data(), groupId, groupOwners.get(groupId));
    if (!owner) { console.warn(`sem dono: ${doc.ref.path}`); continue; }
    seen++;
    const key = `${owner}/${doc.id}`;
    const prev = masters.get(key);
    masters.set(key, prev ? {...prev, sharedGroupIds: [...new Set([...prev.sharedGroupIds, groupId])]} : master);
    if (!apply) continue;
    await db.doc(`groups/${groupId}/placeShares/${doc.id}`).set(share);
    if (deleteSource) await doc.ref.delete();
  }
  for (const [key, master] of masters) {
    if (apply) await db.doc(`users/${key.split('/')[0]}/places/${master.id}`).set(master, {merge: true});
  }
  console.log(`${apply ? 'convertidos' : 'encontrados'}: ${seen} locais; donos distintos: ${new Set([...masters.keys()].map((k) => k.split('/')[0])).size}`);
  if (!apply) console.log('Dry-run: nada foi gravado. Use --apply (e --delete-source para apagar os antigos).');
}

if (require.main === module) main().catch((e) => { console.error(e); process.exit(1); });
module.exports = {convert};
