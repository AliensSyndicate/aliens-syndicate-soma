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
