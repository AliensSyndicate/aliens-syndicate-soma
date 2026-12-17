// Roda no emulador do Firestore (ver "npm test").
const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();

const {DAY} = require('./billing');
const {sweepDeletedGroups} = require('./group_cleanup');

const T0 = Date.UTC(2026, 5, 1);

async function seed(groupId, paidThrough) {
  await db.doc(`groups/${groupId}`).set({id: groupId, memberIds: ['cleanup-user', 'cleanup-user-2']});
  await db.doc(`groups/${groupId}/members/cleanup-user`).set({uid: 'cleanup-user'});
  await db.doc(`groups/${groupId}/members/cleanup-user/history/p1`).set({lat: 1});
  await db.doc(`groups/${groupId}/places/pl1`).set({name: 'Casa'});
  await db.doc(`users/cleanup-user`).set({uid: 'cleanup-user'});
  await db.doc(`groupSubscriptions/${groupId}`).set({
    paidThrough,
    deleteAfter: paidThrough + 14 * DAY,
    activeUntil: paidThrough + 7 * DAY,
  });
}

test('deletes only groups past the retention window, keeping accounts and other groups', async () => {
  await seed('expired', T0);
  await seed('still-inactive', T0 + 10 * DAY); // ainda dentro da janela
  const filesDeleted = [];
  const now = T0 + 15 * DAY;
  const res = await sweepDeletedGroups({db, now, deleteFiles: async (id) => filesDeleted.push(id)});

  assert.deepEqual(res.deleted, ['expired']);
  assert.equal((await db.doc('groups/expired').get()).exists, false);
  assert.equal((await db.doc('groups/expired/members/cleanup-user/history/p1').get()).exists, false, 'subcollections go too');
  assert.equal((await db.doc('groupSubscriptions/expired').get()).exists, false);
  assert.deepEqual(filesDeleted, ['expired']);
  assert.equal((await db.doc('users/cleanup-user').get()).exists, true, 'accounts preserved');
  assert.equal((await db.doc('groups/still-inactive').get()).exists, true, 'other groups preserved');
});

test('revalidates payment right before deleting: a regularised group is kept', async () => {
  await seed('paid-late', T0);
  // A cobrança foi regularizada depois que o documento entrou na fila.
  await db.doc('groupSubscriptions/paid-late').update({paidThrough: T0 + 40 * DAY});
  const files = [];
  const res = await sweepDeletedGroups({db, now: T0 + 15 * DAY, deleteFiles: async (id) => files.push(id)});
  assert.deepEqual(res.deleted, []);
  assert.equal((await db.doc('groups/paid-late').get()).exists, true);
  assert.deepEqual(files, []);
});

test('running twice is harmless (idempotent)', async () => {
  await seed('twice', T0);
  const args = {db, now: T0 + 15 * DAY, deleteFiles: async () => {}};
  const first = await sweepDeletedGroups(args);
  const second = await sweepDeletedGroups(args);
  assert.ok(first.deleted.includes('twice'));
  assert.deepEqual(second.deleted, []);
});
