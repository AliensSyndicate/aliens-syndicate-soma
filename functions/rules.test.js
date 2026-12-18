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
  
}

test('only members read a group and its members\' locations', async () => {
  await seed((db) => twoMemberGroup(db));
  await assertSucceeds(as('bia').doc('groups/g1').get());
  await assertSucceeds(as('bia').doc('groups/g1/members/ana').get());
  await assertFails(as('eve').doc('groups/g1').get());
  await assertFails(as('eve').doc('groups/g1/members/ana').get());
  await assertFails(env.unauthenticatedContext().firestore().doc('groups/g1').get());
});

// Um local é do dono (`users/{uid}/places`); cada grupo guarda uma cópia
// (`groups/{gid}/placeShares`) que só o dono mantém.
const master = (uid, id, shared) => ({id, groupId: '', createdBy: uid, name: 'Casa', sharedGroupIds: shared});
const share = (uid, id, gid) => ({id, groupId: gid, createdBy: uid, name: 'Casa', sharedGroupIds: []});

test('places are private by default; only the owner reads or writes them', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('users/ana/places/p-ana').set(master('ana', 'p-ana', []));
  });
  await assertSucceeds(as('ana').doc('users/ana/places/p-ana').get());
  await assertFails(as('bia').doc('users/ana/places/p-ana').get());
  await assertFails(as('bia').doc('users/ana/places/p-x').set(master('ana', 'p-x', [])));
  await assertFails(as('ana').doc('users/ana/places/p-y').set({...master('ana', 'p-y', []), createdBy: 'bia'}));
  await assertSucceeds(as('ana').doc('users/ana/places/p-ana').update({name: 'Casa nova'}));
});

test('sharing a place with a group: the owner lists it, then the copy is accepted', async () => {
  await seed((db) => twoMemberGroup(db));
  const db = as('ana');
  // sem listar o grupo no local do dono, a cópia é recusada
  await assertFails(db.doc('groups/g1/placeShares/p1').set(share('ana', 'p1', 'g1')));
  // dono grava local + cópia no mesmo lote
  const batch = db.batch();
  batch.set(db.doc('users/ana/places/p1'), master('ana', 'p1', ['g1']));
  batch.set(db.doc('groups/g1/placeShares/p1'), share('ana', 'p1', 'g1'));
  await assertSucceeds(batch.commit());
  await assertSucceeds(as('bia').doc('groups/g1/placeShares/p1').get());
  await assertFails(as('eve').doc('groups/g1/placeShares/p1').get());
});

test('only the owner edits or removes a shared copy; members cannot forge one', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('users/ana/places/p1').set(master('ana', 'p1', ['g1']));
    await db.doc('groups/g1/placeShares/p1').set(share('ana', 'p1', 'g1'));
  });
  await assertFails(as('bia').doc('groups/g1/placeShares/p1').update({name: 'Roubada'}));
  await assertFails(as('bia').doc('groups/g1/placeShares/p1').delete());
  // bia não consegue publicar "em nome" da ana nem um local próprio sem listar o grupo
  await assertFails(as('bia').doc('groups/g1/placeShares/p-fake').set(share('ana', 'p-fake', 'g1')));
  await assertFails(as('bia').doc('groups/g1/placeShares/p-bia').set(share('bia', 'p-bia', 'g1')));
  await assertSucceeds(as('ana').doc('groups/g1/placeShares/p1').update({name: 'Casa nova', groupId: 'g1', createdBy: 'ana'}));
  await assertSucceeds(as('ana').doc('groups/g1/placeShares/p1').delete());
});

test('copies of someone who left the group stop showing there', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groups/g1/placeShares/p-carl').set(share('carl', 'p-carl', 'g1'));
    await db.doc('groups/g1/placeShares/p-ana').set(share('ana', 'p-ana', 'g1'));
  });
  await assertFails(as('bia').doc('groups/g1/placeShares/p-carl').get());
  await assertSucceeds(as('bia').doc('groups/g1/placeShares/p-ana').get());
  // quem saiu ainda pode retirar a própria cópia
  await assertSucceeds(as('carl').doc('groups/g1/placeShares/p-carl').delete());
});

test('inactive Plus group is hidden and blocked; active one works', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groupSubscriptions/g1').set({ownerUid: 'ana', maxMembers: 5, activeUntil: NOW - 1000, deleteAfter: NOW + 1000});
  });
  await assertFails(as('bia').doc('groups/g1').get());
  await assertFails(as('bia').doc('groups/g1/members/ana').get());
  await assertFails(as('bia').doc('groups/g1/members/ana').get());
  // Renovou: o servidor estende `activeUntil` e o acesso volta sozinho.
  await env.withSecurityRulesDisabled((ctx) => ctx.firestore().doc('groupSubscriptions/g1').update({activeUntil: NOW + 86400000}));
  await assertSucceeds(as('bia').doc('groups/g1').get());
});

test('no extra seat without upgrade: capacity is enforced server-side', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db, 'g5', ['c', 'd', 'e']); // 5 membros
    await db.doc('groupSubscriptions/g5').set({ownerUid: 'ana', maxMembers: 5, activeUntil: NOW + 86400000});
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
    await db.doc('groupSubscriptions/g1').set({ownerUid: 'ana', maxMembers: 5, activeUntil: NOW + 86400000});
  });
  await assertFails(as('ana').doc('groupSubscriptions/g1').update({maxMembers: 100}));
  await assertFails(as('ana').doc('groupSubscriptions/g2').set({ownerUid: 'ana', maxMembers: 100, activeUntil: NOW * 2}));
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

// ---- Push -------------------------------------------------------------------

test('device tokens belong to their owner', async () => {
  await seed(async () => {});
  const dev = {token: 'abc', platform: 'android', locale: 'pt-BR', updatedAt: NOW};
  await assertSucceeds(as('ana').doc('users/ana/devices/d1').set(dev));
  await assertSucceeds(as('ana').doc('users/ana/devices/d1').get());
  await assertFails(as('bia').doc('users/ana/devices/d1').get());
  await assertFails(as('bia').doc('users/ana/devices/d2').set(dev));
  await assertFails(as('ana').doc('users/ana/devices/d3').set({...dev, token: ''}));
  await assertFails(as('ana').doc('users/ana/devices/d3').set({...dev, platform: 'web'}));
  await assertSucceeds(as('ana').doc('users/ana/devices/d1').delete());
});

test('Plus group: only the payer adds or removes members; anyone can still leave', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db, 'g1', ['caio']); // ana, bia, caio
    await db.doc('groupSubscriptions/g1').set({ownerUid: 'ana', maxMembers: 10, activeUntil: NOW + 86400000});
    await db.doc('connections/ana_zed').set({uids: ['ana', 'zed']});
    await db.doc('connections/bia_zed').set({uids: ['bia', 'zed']});
  });
  // a regular member can neither remove nor add
  await assertFails(as('bia').doc('groups/g1').update({memberIds: ['ana', 'bia']}));
  await assertFails(as('bia').doc('groups/g1').update({memberIds: ['ana', 'bia', 'caio', 'zed']}));
  // the payer can
  await assertSucceeds(as('ana').doc('groups/g1').update({memberIds: ['ana', 'bia', 'caio', 'zed']}));
  await assertSucceeds(as('ana').doc('groups/g1').update({memberIds: ['ana', 'bia', 'caio']}));
  // leaving is always allowed
  await assertSucceeds(as('caio').doc('groups/g1').update({memberIds: ['ana', 'bia']}));
});

test('common group (no subscription): any member still removes another', async () => {
  await seed(async (db) => { await twoMemberGroup(db, 'g1', ['caio']); });
  await assertSucceeds(as('bia').doc('groups/g1').update({memberIds: ['ana', 'bia']}));
});

test('the payer lists their own subscriptions, nobody else\'s', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groupSubscriptions/g1').set({ownerUid: 'ana', maxMembers: 5, activeUntil: NOW - 1000, deleteAfter: NOW + 1000});
  });
  // even inactive (the group itself is hidden) the payer can see and recover it
  await assertSucceeds(as('ana').collection('groupSubscriptions').where('ownerUid', '==', 'ana').get());
  await assertFails(as('bia').collection('groupSubscriptions').where('ownerUid', '==', 'ana').get());
});

// ---- Histórico (Plus) ----------------------------------------------------------

const POINT = {id: 'p1', lat: -23.55, lng: -46.63, accuracy: 10, speed: 0, timestamp: NOW};

test('history: only in an active Plus group, and only for those allowed the exact location', async () => {
  await seed(async (db) => {
    await sharingGroup(db, PREFS); // bia: approximate, caio: none, dani: exact
    await db.doc('groupSubscriptions/g1').set({ownerUid: 'dani', maxMembers: 10, activeUntil: NOW + 86400000, deleteAfter: NOW + 2 * 86400000});
    await db.doc('groups/g1/members/ana/history/p0').set(POINT);
  });
  // the owner records and reads; the others read only with the exact level
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/history/p1').set(POINT));
  await assertSucceeds(as('ana').collection('groups/g1/members/ana/history').get());
  await assertSucceeds(as('dani').collection('groups/g1/members/ana/history').get());
  await assertFails(as('bia').collection('groups/g1/members/ana/history').get());
  await assertFails(as('caio').collection('groups/g1/members/ana/history').get());
  // nobody writes someone else's history
  await assertFails(as('dani').doc('groups/g1/members/ana/history/p9').set(POINT));
});

test('history: not recorded or read in a common group, nor once sharing is paused', async () => {
  await seed(async (db) => {
    await sharingGroup(db, null);
    await db.doc('groups/g1/members/ana/history/p0').set(POINT);
  });
  await assertFails(as('ana').doc('groups/g1/members/ana/history/p1').set(POINT));
  await assertFails(as('ana').collection('groups/g1/members/ana/history').get());
  await assertFails(as('dani').collection('groups/g1/members/ana/history').get());

  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('groupSubscriptions/g1').set({ownerUid: 'dani', maxMembers: 10, activeUntil: NOW + 86400000, deleteAfter: NOW + 2 * 86400000});
    await db.doc('groups/g1/members/ana').update({sharingLocation: false});
  });
  await assertSucceeds(as('ana').collection('groups/g1/members/ana/history').get());
  await assertFails(as('dani').collection('groups/g1/members/ana/history').get());
});

test('history: an expired Plus group records and shows nothing; the owner can erase their own', async () => {
  await seed(async (db) => {
    await sharingGroup(db, null);
    await db.doc('groupSubscriptions/g1').set({ownerUid: 'dani', maxMembers: 10, activeUntil: NOW - 1000, deleteAfter: NOW + 1000});
  });
  await assertFails(as('ana').doc('groups/g1/members/ana/history/p1').set(POINT));
  await env.withSecurityRulesDisabled((ctx) => ctx.firestore().doc('groupSubscriptions/g1').update({activeUntil: NOW + 86400000}));
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/history/p1').set(POINT));
  await assertFails(as('dani').doc('groups/g1/members/ana/history/p1').delete());
  await assertSucceeds(as('ana').doc('groups/g1/members/ana/history/p1').delete());
});

// ---- Modo Destino (Plus) ----
const trip = (type) => ({id: 'e1', groupId: 'g1', type, actorUid: 'ana', actorName: 'Ana', createdAt: NOW, placeName: 'Casa'});

test('destination events exist only in a Plus group with an active subscription; others stay open', async () => {
  await seed(async (db) => {
    await sharingGroup(db, null);
  });
  await assertSucceeds(as('ana').doc('groups/g1/events/e0').set(trip('arrival')));
  await assertFails(as('ana').doc('groups/g1/events/e1').set(trip('destinationArrived')));
  await env.withSecurityRulesDisabled((ctx) =>
    ctx.firestore().doc('groupSubscriptions/g1').set({ownerUid: 'dani', maxMembers: 10, activeUntil: NOW + 86400000, deleteAfter: NOW + 2 * 86400000}));
  for (const t of ['destinationDeparted', 'destinationArrived', 'destinationEnded', 'destinationStopped', 'destinationDelayed']) {
    await assertSucceeds(as('ana').doc(`groups/g1/events/${t}`).set(trip(t)));
  }
  await assertFails(as('bia').doc('groups/g1/events/forged').set(trip('destinationArrived'))); // actorUid must be the caller
  await env.withSecurityRulesDisabled((ctx) => ctx.firestore().doc('groupSubscriptions/g1').update({activeUntil: NOW - 1000}));
  await assertFails(as('ana').doc('groups/g1/events/late').set(trip('destinationEnded')));
});

// ---- Acompanhar (Plus) ----
const plusSub = (db, active = true) => db.doc('groupSubscriptions/g1').set({
  ownerUid: 'dani', maxMembers: 10, activeUntil: active ? NOW + 86400000 : NOW - 1000, deleteAfter: NOW + 2 * 86400000,
});
const ask = (by, target) => ({followerUid: by, targetUid: target, status: 'pending', createdAt: NOW});
const HOURS = 3600000;

test('follow: needs Plus, is asked by the follower only, and only the followed person accepts', async () => {
  await seed(async (db) => sharingGroup(db, null));
  await assertFails(as('bia').doc('groups/g1/follows/bia_ana').set(ask('bia', 'ana'))); // common group
  await env.withSecurityRulesDisabled((ctx) => plusSub(ctx.firestore()));
  await assertSucceeds(as('bia').doc('groups/g1/follows/bia_ana').set(ask('bia', 'ana')));
  await assertFails(as('caio').doc('groups/g1/follows/bia_ana').set(ask('caio', 'ana'))); // wrong id / not the follower
  await assertFails(as('bia').doc('groups/g1/follows/bia_bia').set(ask('bia', 'bia'))); // not yourself
  await assertFails(as('bia').doc('groups/g1/follows/bia_dani').set({...ask('bia', 'dani'), status: 'approved'})); // cannot self-approve
  await assertFails(as('eve').doc('groups/g1/follows/eve_ana').set(ask('eve', 'ana'))); // outsider
  // visible only to the two sides
  await assertSucceeds(as('ana').doc('groups/g1/follows/bia_ana').get());
  await assertSucceeds(as('bia').doc('groups/g1/follows/bia_ana').get());
  await assertFails(as('caio').doc('groups/g1/follows/bia_ana').get());
  await assertSucceeds(as('ana').collection('groups/g1/follows').where('targetUid', '==', 'ana').get());
  // follower cannot approve; target can, for at most 12 hours
  await assertFails(as('bia').doc('groups/g1/follows/bia_ana').update({status: 'approved', expiresAt: NOW + HOURS}));
  await assertFails(as('ana').doc('groups/g1/follows/bia_ana').update({status: 'approved', expiresAt: NOW + 13 * HOURS}));
  await assertFails(as('ana').doc('groups/g1/follows/bia_ana').update({status: 'approved', expiresAt: NOW + HOURS, followerUid: 'caio'}));
  await assertSucceeds(as('ana').doc('groups/g1/follows/bia_ana').update({status: 'approved', expiresAt: Date.now() + 2 * HOURS}));
});

test('follow: the accepted follower reads the exact position even if the person hid it; it ends on revoke or expiry', async () => {
  // bia is "approximate" and caio "none" by privacy settings; neither reads the exact doc
  await seed(async (db) => { await sharingGroup(db, PREFS); await plusSub(db); });
  await assertFails(as('caio').doc('groups/g1/members/ana/locations/exact').get());
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc('groups/g1/follows/caio_ana').set({...ask('caio', 'ana'), status: 'approved', expiresAt: Date.now() + 2 * HOURS});
    await db.doc('groups/g1/follows/bia_ana').set(ask('bia', 'ana')); // still pending: grants nothing
  });
  await assertSucceeds(as('caio').doc('groups/g1/members/ana/locations/exact').get());
  await assertFails(as('bia').doc('groups/g1/members/ana/locations/exact').get());
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc('sharingPrefs/dani').set({defaultLevel: 'none'});
    await ctx.firestore().doc('groups/g1/members/dani/locations/exact').set({groupId: 'g1', lat: 1, lng: 1, timestamp: NOW});
  });
  await assertFails(as('caio').doc('groups/g1/members/dani/locations/exact').get()); // only the person who accepted
  // either side can end it
  await assertSucceeds(as('ana').doc('groups/g1/follows/caio_ana').delete());
  await assertFails(as('caio').doc('groups/g1/members/ana/locations/exact').get());
  // expired consent grants nothing
  await env.withSecurityRulesDisabled((ctx) =>
    ctx.firestore().doc('groups/g1/follows/caio_ana').set({...ask('caio', 'ana'), status: 'approved', expiresAt: Date.now() - 1000}));
  await assertFails(as('caio').doc('groups/g1/members/ana/locations/exact').get());
  await assertSucceeds(as('caio').doc('groups/g1/follows/caio_ana').delete());
});

test('follow: consent stops working when the Plus subscription lapses', async () => {
  await seed(async (db) => { await sharingGroup(db, PREFS); await plusSub(db, false); });
  await env.withSecurityRulesDisabled((ctx) =>
    ctx.firestore().doc('groups/g1/follows/caio_ana').set({...ask('caio', 'ana'), status: 'approved', expiresAt: Date.now() + 2 * HOURS}));
  await assertFails(as('caio').doc('groups/g1/members/ana/locations/exact').get());
});

test('a member can list their groups with the app query (free and Plus)', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groups/g2').set({ownerId: 'bia', memberIds: ['bia'], name: 'Plus'});
    await db.doc('groupSubscriptions/g2').set({ownerUid: 'bia', activeUntil: NOW + 86400000, maxMembers: 5, status: 'active'});
  });
  await assertSucceeds(as('ana').collection('groups').where('memberIds', 'array-contains', 'ana').get()); // free only
  const snap = await assertSucceeds(as('bia').collection('groups').where('memberIds', 'array-contains', 'bia').get());
  assert.equal(snap.size, 2);
});

test('a member can list the group\'s shared places without filters', async () => {
  await seed(async (db) => {
    await twoMemberGroup(db);
    await db.doc('groups/g1/placeShares/p1').set(share('ana', 'p1', 'g1'));
  });
  const snap = await assertSucceeds(as('bia').collection('groups/g1/placeShares').get());
  assert.equal(snap.size, 1);
  await assertFails(as('eve').collection('groups/g1/placeShares').get());
});
