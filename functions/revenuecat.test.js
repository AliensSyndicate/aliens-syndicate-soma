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

test('events without a group attribute are ignored', () => {
  assert.equal(normalize(ev({subscriber_attributes: {}})), null);
});

test('purchase, billing issue and late renewal drive the group status', async () => {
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
