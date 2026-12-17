// Testa firebase/firestore.rules no Emulator Suite:
//   npm test   (sobe o emulador do Firestore e roda todos os *.test.js)
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');

const NOW = Date.now();
let env;

test.before(async () => {
  const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080').split(':');
  env = await initializeTestEnvironment({
    projectId: 'demo-bruci-rules',
    firestore: {
      host,
      port: Number(port),
      rules: fs.readFileSync(path.join(__dirname, '../firebase/firestore.rules'), 'utf8'),
    },
  });
});
test.after(async () => env && env.cleanup());

async function seed(fn) {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => fn(ctx.firestore()));
}
const as = (uid) => env.authenticatedContext(uid).firestore();

async function twoMemberGroup(db, gid = 'g1', extra = []) {
  await db.doc(`groups/${gid}`).set({ownerId: 'ana', memberIds: ['ana', 'bia', ...extra], name: 'Família'});
  await db.doc(`groups/${gid}/members/ana`).set({uid: 'ana', groupId: gid, location: {timestamp: NOW}});
  await db.doc(`groups/${gid}/places/p-ana`).set({groupId: gid, createdBy: 'ana', name: 'Casa'});
}

test('only members read a group and its members\' locations', async () => {
  await seed((db) => twoMemberGroup(db));
  await assertSucceeds(as('bia').doc('groups/g1').get());
  await assertSucceeds(as('bia').doc('groups/g1/members/ana').get());
  await assertFails(as('eve').doc('groups/g1').get());
  await assertFails(as('eve').doc('groups/g1/members/ana').get());
  await assertFails(env.unauthenticatedContext().firestore().doc('groups/g1').get());
});

test('only the place creator edits or deletes; any member can create their own', async () => {
  await seed((db) => twoMemberGroup(db));
  await assertFails(as('bia').doc('groups/g1/places/p-ana').update({name: 'Roubada'}));
  await assertFails(as('bia').doc('groups/g1/places/p-ana').delete());
  await assertSucceeds(as('ana').doc('groups/g1/places/p-ana').update({name: 'Casa nova', groupId: 'g1', createdBy: 'ana'}));
  await assertSucceeds(as('bia').doc('groups/g1/places/p-bia').set({groupId: 'g1', createdBy: 'bia', name: 'Escola'}));
  // Não dá para criar local em nome de outra pessoa.
  await assertFails(as('bia').doc('groups/g1/places/p-fake').set({groupId: 'g1', createdBy: 'ana', name: 'X'}));
  await assertSucceeds(as('ana').doc('groups/g1/places/p-ana').delete());
});

test('places of someone who left the group stop showing there', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groups/g1/places/p-carl').set({groupId: 'g1', createdBy: 'carl', name: 'Do Carl'});
  });
  await assertFails(as('bia').doc('groups/g1/places/p-carl').get());
  await assertSucceeds(as('bia').doc('groups/g1/places/p-ana').get());
});

test('inactive Plus group is hidden and blocked; active one works', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groupSubscriptions/g1').set({createdBy: 'ana', maxMembers: 5, activeUntil: NOW - 1000, deleteAfter: NOW + 1000});
  });
  await assertFails(as('bia').doc('groups/g1').get());
  await assertFails(as('bia').doc('groups/g1/members/ana').get());
  await assertFails(as('bia').doc('groups/g1/places/p-ana').get());
  // Renovou: o servidor estende `activeUntil` e o acesso volta sozinho.
  await env.withSecurityRulesDisabled((ctx) => ctx.firestore().doc('groupSubscriptions/g1').update({activeUntil: NOW + 86400000}));
  await assertSucceeds(as('bia').doc('groups/g1').get());
});

test('no extra seat without upgrade: capacity is enforced server-side', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db, 'g5', ['c', 'd', 'e']); // 5 membros
    await db.doc('groupSubscriptions/g5').set({createdBy: 'ana', maxMembers: 5, activeUntil: NOW + 86400000});
    await db.doc('connections/ana_zed').set({uids: ['ana', 'zed']});
  });
  await assertFails(as('ana').doc('groups/g5').update({memberIds: ['ana', 'bia', 'c', 'd', 'e', 'zed']}));
  // Depois do upgrade confirmado (webhook grava a nova capacidade), a vaga existe.
  await env.withSecurityRulesDisabled((ctx) => ctx.firestore().doc('groupSubscriptions/g5').update({maxMembers: 10}));
  await assertSucceeds(as('ana').doc('groups/g5').update({memberIds: ['ana', 'bia', 'c', 'd', 'e', 'zed']}));
});

test('clients can never write subscriptions; members can read them', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groupSubscriptions/g1').set({createdBy: 'ana', maxMembers: 5, activeUntil: NOW + 86400000});
  });
  await assertFails(as('ana').doc('groupSubscriptions/g1').update({maxMembers: 100}));
  await assertFails(as('ana').doc('groupSubscriptions/g2').set({createdBy: 'ana', maxMembers: 100, activeUntil: NOW * 2}));
  await assertSucceeds(as('bia').doc('groupSubscriptions/g1').get());
  await assertFails(as('eve').doc('groupSubscriptions/g1').get());
});

// ---- Privacidade por conexão -------------------------------------------------

async function sharingGroup(db, prefs) {
  await db.doc('groups/g1').set({ownerId: 'ana', memberIds: ['ana', 'bia', 'caio', 'dani'], name: 'Família'});
  for (const u of ['ana', 'bia', 'caio', 'dani']) {
    await db.doc(`groups/g1/members/${u}`).set({uid: u, groupId: 'g1', sharingLocation: true});
  }
  await db.doc('groups/g1/members/ana/locations/exact').set({groupId: 'g1', lat: -23.5505, lng: -46.6333, timestamp: NOW});
  await db.doc('groups/g1/members/ana/locations/approx').set({groupId: 'g1', lat: -23.55, lng: -46.63, timestamp: NOW});
  if (prefs) await db.doc('sharingPrefs/ana').set(prefs);
}

const PREFS = {defaultLevel: 'exact', levels: {bia: 'approximate', caio: 'none'}};

test('a restriction by connection wins over group membership', async () => {
  await seed((db) => sharingGroup(db, PREFS));
  // dani: sem regra própria => nível padrão (exato)
  await assertSucceeds(as('dani').doc('groups/g1/members/ana/locations/exact').get());
  // bia: só aproximada
  await assertFails(as('bia').doc('groups/g1/members/ana/locations/exact').get());
  await assertSucceeds(as('bia').doc('groups/g1/members/ana/locations/approx').get());
  // caio: nada, mesmo estando no mesmo grupo
  await assertFails(as('caio').doc('groups/g1/members/ana/locations/exact').get());
  await assertFails(as('caio').doc('groups/g1/members/ana/locations/approx').get());
  // o perfil continua visível a todos os membros, mas sem posição
  await assertSucceeds(as('caio').doc('groups/g1/members/ana').get());
  // quem não é do grupo nunca vê
  await assertFails(as('eve').doc('groups/g1/members/ana/locations/approx').get());
  // a própria pessoa sempre vê as suas
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/locations/exact').get());
});

test('a default level of none hides the person from everyone without a rule', async () => {
  await seed((db) => sharingGroup(db, {defaultLevel: 'none', levels: {bia: 'exact'}}));
  await assertSucceeds(as('bia').doc('groups/g1/members/ana/locations/exact').get());
  await assertFails(as('dani').doc('groups/g1/members/ana/locations/approx').get());
});

test('only the owner writes positions, and only while sharing is on', async () => {
  await seed((db) => sharingGroup(db, PREFS));
  const pos = {groupId: 'g1', lat: 1, lng: 2, timestamp: NOW + 1000};
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/locations/exact').set(pos));
  await assertFails(as('bia').doc('groups/g1/members/ana/locations/exact').set(pos));
  // primeira gravação (documento ainda não existe) também passa
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/locations/exact').delete());
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/locations/exact').set({...pos, timestamp: NOW + 500}));
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/locations/exact').set(pos));
  // um fix mais antigo que o guardado é recusado
  await assertFails(as('ana').doc('groups/g1/members/ana/locations/exact').set({...pos, timestamp: NOW - 5000}));
  // nível desconhecido não existe
  await assertFails(as('ana').doc('groups/g1/members/ana/locations/other').set(pos));
  // pausado: não grava
  await env.withSecurityRulesDisabled(async (ctx) => ctx.firestore().doc('groups/g1/members/ana').update({sharingLocation: false}));
  await assertFails(as('ana').doc('groups/g1/members/ana/locations/exact').set({...pos, timestamp: NOW + 2000}));
});

test('preferences are private to their owner', async () => {
  await seed((db) => sharingGroup(db, PREFS));
  await assertSucceeds(as('ana').doc('sharingPrefs/ana').get());
  await assertFails(as('bia').doc('sharingPrefs/ana').get());
  await assertFails(as('bia').doc('sharingPrefs/ana').set({defaultLevel: 'exact'}));
  await assertSucceeds(as('ana').doc('sharingPrefs/ana').set({defaultLevel: 'none', levels: {}}));
});

test('the profile document can no longer carry a position', async () => {
  await seed((db) => sharingGroup(db, PREFS));
  await assertFails(as('ana').doc('groups/g1/members/ana').update({location: {lat: 1, lng: 2, timestamp: NOW + 9}}));
  await assertSucceeds(as('ana').doc('groups/g1/members/ana').update({sharingLocation: false}));
});

test('pausing, leaving and removal can delete stored positions', async () => {
  await seed((db) => sharingGroup(db, PREFS));
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/locations/exact').delete());
  // outro membro ao remover alguém também apaga a posição dela
  await assertSucceeds(as('bia').doc('groups/g1/members/ana/locations/approx').delete());
  await assertFails(as('eve').doc('groups/g1/members/ana/locations/approx').delete());
});

// ---- Convites -----------------------------------------------------------------

test('invites and join requests: members read, nobody writes from the client', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groupInvites/h1').set({groupId: 'g1', createdBy: 'ana', expiresAt: NOW + 1000, revokedAt: null});
    await db.doc('groupJoinRequests/g1_eve').set({groupId: 'g1', uid: 'eve', status: 'pending'});
  });
  await assertSucceeds(as('bia').collection('groupInvites').where('groupId', '==', 'g1').get());
  await assertFails(as('eve').collection('groupInvites').where('groupId', '==', 'g1').get());
  await assertSucceeds(as('bia').collection('groupJoinRequests').where('groupId', '==', 'g1').get());
  // a própria pessoa lê a sua solicitação, mas não a dos outros
  await assertSucceeds(as('eve').doc('groupJoinRequests/g1_eve').get());
  await assertFails(as('zed').doc('groupJoinRequests/g1_eve').get());
  // criar, aprovar ou revogar só pela Function
  await assertFails(as('bia').doc('groupInvites/h2').set({groupId: 'g1', createdBy: 'bia', expiresAt: NOW + 1}));
  await assertFails(as('bia').doc('groupInvites/h1').update({revokedAt: NOW}));
  await assertFails(as('eve').doc('groupJoinRequests/g1_eve').update({status: 'approved'}));
  await assertFails(as('eve').doc('groupJoinRequests/g1_eve2').set({groupId: 'g1', uid: 'eve', status: 'approved'}));
  // e ninguém se auto-adiciona ao grupo por fora
  await assertFails(as('eve').doc('groups/g1').update({memberIds: ['ana', 'bia', 'eve']}));
});
