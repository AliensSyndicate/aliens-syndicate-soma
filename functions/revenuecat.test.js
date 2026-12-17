const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();
const {normalize, handle, maxMembersOf} = require('./revenuecat');
const {DAY} = require('./billing');

const T0 = Date.UTC(2026, 6, 1);
const ev = (over) => ({event: {id: 'x', event_timestamp_ms: T0, type: 'INITIAL_PURCHASE', product_id: 'bruci_plus_10',
  app_user_id: 'payer-1', expiration_at_ms: T0 + 30 * DAY, subscriber_attributes: {groupId: {value: 'rc-g1'}}, ...over}});

test('product ids map to known tiers only', () => {
  assert.equal(maxMembersOf('bruci_plus_10'), 10);
  assert.equal(maxMembersOf('bruci_plus_7'), null);
  assert.equal(maxMembersOf('other'), null);
});

test('events with neither a group attribute nor a transaction id are ignored', () => {
  assert.equal(normalize(ev({subscriber_attributes: {}})), null);
  assert.ok(normalize(ev({subscriber_attributes: {}, original_transaction_id: 'tx1'})));
});

async function seedGroup(id, members) {
  await db.doc(`groups/${id}`).set({name: `Grupo ${id}`, ownerId: members[0], memberIds: members});
}

test('purchase, billing issue and late renewal drive the group status', async () => {
  await seedGroup('rc-g1', ['payer-1', 'x']);
  await handle(db, ev({id: 'p1'}));
  let sub = (await db.doc('groupSubscriptions/rc-g1').get()).data();
  assert.equal(sub.maxMembers, 10);
  assert.equal(sub.ownerUid, 'payer-1');
  assert.equal(sub.status, 'active');

  await handle(db, ev({id: 'b1', type: 'BILLING_ISSUE', event_timestamp_ms: T0 + 30 * DAY}));
  sub = (await db.doc('groupSubscriptions/rc-g1').get()).data();
  assert.equal(sub.cancelledVoluntarily, false);
  assert.equal(sub.deleteAfter, T0 + 30 * DAY + 14 * DAY);

  const r = await handle(db, ev({id: 'r1', type: 'RENEWAL', event_timestamp_ms: T0 + 36 * DAY, expiration_at_ms: T0 + 60 * DAY}));
  assert.equal(r.reason, 'applied');
  sub = (await db.doc('groupSubscriptions/rc-g1').get()).data();
  assert.equal(sub.status, 'active');
  assert.equal(sub.paidThrough, T0 + 60 * DAY);

  // O mesmo evento reenviado não muda nada.
  assert.equal((await handle(db, ev({id: 'r1', type: 'RENEWAL', event_timestamp_ms: T0 + 36 * DAY, expiration_at_ms: T0 + 60 * DAY}))).reason, 'duplicate');
});

test('a purchase for a group the payer does not belong to (or that does not exist) is ignored', async () => {
  await seedGroup('rc-g2', ['someone']);
  const r = await handle(db, ev({id: 'q1', subscriber_attributes: {groupId: {value: 'rc-g2'}}}));
  assert.equal(r.reason, 'not-member');
  assert.equal((await db.doc('groupSubscriptions/rc-g2').get()).exists, false);
  const none = await handle(db, ev({id: 'q2', subscriber_attributes: {groupId: {value: 'rc-nao-existe'}}}));
  assert.equal(none.reason, 'not-member');
});

test('only the registered payer can change the subscription of a group', async () => {
  await seedGroup('rc-g3', ['payer-3', 'intruso']);
  await handle(db, ev({id: 's1', app_user_id: 'payer-3', subscriber_attributes: {groupId: {value: 'rc-g3'}}}));
  const r = await handle(db, ev({id: 's2', app_user_id: 'intruso', type: 'PRODUCT_CHANGE', product_id: 'bruci_plus_50',
    event_timestamp_ms: T0 + DAY, subscriber_attributes: {groupId: {value: 'rc-g3'}}}));
  assert.equal(r.reason, 'not-payer');
  assert.equal((await db.doc('groupSubscriptions/rc-g3').get()).data().maxMembers, 10);
});

test('renewals follow the original transaction even if the client attribute now names another group', async () => {
  await seedGroup('rc-g4', ['payer-4']);
  await seedGroup('rc-g5', ['payer-4']);
  await handle(db, ev({id: 't1', app_user_id: 'payer-4', original_transaction_id: 'orig-4',
    subscriber_attributes: {groupId: {value: 'rc-g4'}}}));
  const r = await handle(db, ev({id: 't2', type: 'RENEWAL', app_user_id: 'payer-4', original_transaction_id: 'orig-4',
    event_timestamp_ms: T0 + 30 * DAY, expiration_at_ms: T0 + 60 * DAY,
    subscriber_attributes: {groupId: {value: 'rc-g5'}}}));
  assert.equal(r.reason, 'applied');
  assert.equal((await db.doc('groupSubscriptions/rc-g4').get()).data().paidThrough, T0 + 60 * DAY);
  assert.equal((await db.doc('groupSubscriptions/rc-g5').get()).exists, false);
  assert.equal((await db.doc('groupSubscriptions/rc-g4').get()).data().groupName, 'Grupo rc-g4');
});
