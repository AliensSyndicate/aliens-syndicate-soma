const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();
const {purgeOldHistory, purgeMemberData, RETENTION_MS} = require('./history');

const NOW = Date.UTC(2026, 7, 1);
const DAY = 24 * 60 * 60 * 1000;

test('points older than 30 days are deleted, newer ones stay, and a second run changes nothing', async () => {
  const base = 'groups/hist-g1/members/hist-ana/history';
  await db.doc(`${base}/old1`).set({timestamp: NOW - 31 * DAY});
  await db.doc(`${base}/old2`).set({timestamp: NOW - 45 * DAY});
  await db.doc(`${base}/edge`).set({timestamp: NOW - RETENTION_MS}); // exatamente 30 dias: fica
  await db.doc(`${base}/new1`).set({timestamp: NOW - 2 * DAY});
  // outro grupo e outra pessoa também são varridos (collection group)
  await db.doc('groups/hist-g2/members/hist-bia/history/old3').set({timestamp: NOW - 100 * DAY});

  const r = await purgeOldHistory({db, now: NOW, batchSize: 2});
  assert.equal(r.deleted, 3);
  const left = (await db.collection(base).get()).docs.map((d) => d.id).sort();
  assert.deepEqual(left, ['edge', 'new1']);
  assert.equal((await db.doc('groups/hist-g2/members/hist-bia/history/old3').get()).exists, false);

  assert.equal((await purgeOldHistory({db, now: NOW})).deleted, 0);
});

test('leaving also ends any "follow" they were part of, on either side', async () => {
  const f = 'groups/hist-g4/follows';
  await db.doc(`${f}/a_b`).set({followerUid: 'hist-a', targetUid: 'hist-b'});
  await db.doc(`${f}/b_c`).set({followerUid: 'hist-b', targetUid: 'hist-c'});
  await db.doc(`${f}/a_c`).set({followerUid: 'hist-a', targetUid: 'hist-c'});
  await purgeMemberData(db, 'hist-g4', 'hist-b');
  const left = (await db.collection(f).get()).docs.map((d) => d.id);
  assert.deepEqual(left, ['a_c']);
});

test('who leaves a group takes their history and positions with them, nobody else does', async () => {
  await db.doc('groups/hist-g3/members/hist-cai/history/a').set({timestamp: NOW});
  await db.doc('groups/hist-g3/members/hist-cai/locations/exact').set({timestamp: NOW});
  await db.doc('groups/hist-g3/members/hist-dan/history/b').set({timestamp: NOW});
  await purgeMemberData(db, 'hist-g3', 'hist-cai');
  assert.equal((await db.doc('groups/hist-g3/members/hist-cai/history/a').get()).exists, false);
  assert.equal((await db.doc('groups/hist-g3/members/hist-cai/locations/exact').get()).exists, false);
  assert.equal((await db.doc('groups/hist-g3/members/hist-dan/history/b').get()).exists, true);
});

const {endGroupIfPayerLeft} = require('./payer_left');
const {applyBillingEvent, statusAt} = require('./billing');

test('when the payer leaves, the Plus group ends: inactive now, deleted after the retention, never revived by a renewal', async () => {
  const ref = db.doc('groupSubscriptions/hist-g5');
  await ref.set({ownerUid: 'hist-payer', maxMembers: 10, paidThrough: NOW + 20 * DAY, activeUntil: NOW + 27 * DAY, deleteAfter: NOW + 34 * DAY, lastEventAt: NOW - DAY});
  assert.equal(await endGroupIfPayerLeft({db, groupId: 'hist-g5', uid: 'hist-other', now: NOW}), 'not-payer');
  assert.equal(await endGroupIfPayerLeft({db, groupId: 'hist-nope', uid: 'hist-payer', now: NOW}), 'no-subscription');
  assert.equal((await ref.get()).data().activeUntil, NOW + 27 * DAY, 'someone else leaving changes nothing');

  assert.equal(await endGroupIfPayerLeft({db, groupId: 'hist-g5', uid: 'hist-payer', now: NOW}), 'ended');
  const sub = (await ref.get()).data();
  assert.equal(sub.ended, true);
  assert.equal(statusAt(sub, NOW + 1000), 'inactive', 'hidden right away, data kept');
  assert.equal(statusAt(sub, NOW + 8 * DAY), 'deleted', 'deletion follows the usual retention');
  assert.equal(sub.deleteAfter, NOW + 7 * DAY);
  assert.equal(await endGroupIfPayerLeft({db, groupId: 'hist-g5', uid: 'hist-payer', now: NOW + DAY}), 'already');

  const renewal = applyBillingEvent(sub, {id: 'ev-x', at: NOW + 2 * DAY, type: 'RENEWAL', expiresAt: NOW + 40 * DAY});
  assert.equal(renewal.changed, false);
  assert.equal(renewal.reason, 'ended');
});
