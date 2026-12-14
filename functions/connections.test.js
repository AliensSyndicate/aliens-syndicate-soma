// Runs against the Firestore emulator:
//   firebase emulators:exec --only firestore --project demo-bruci "npm --prefix functions test"
const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');

initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();
const {connections, pairId} = require('./connections');
const {ensureUserCode, normalizeCode} = require('./user_codes');

const call = (uid, data) => connections.run({auth: {uid}, data, rawRequest: {}, acceptsStreaming: false});

async function person(uid, firstName, lastName) {
  await db.doc(`users/${uid}`).set({uid, firstName, lastName, email: `${uid}@example.com`, photoUrl: null});
  return ensureUserCode(uid);
}

test('codes are normalised', () => {
  assert.equal(normalizeCode(' #ab12cd34 '), 'AB12CD34');
  assert.equal(normalizeCode('short'), null);
  assert.equal(normalizeCode('AB12CD3!'), null);
  assert.equal(normalizeCode(null), null);
});

test('request, accept, follow back and unfollow', async () => {
  const codeA = await person('ana', 'Ana', 'Lima');
  await person('bia', 'Bia', 'Costa');
  assert.match(codeA, /^[A-Z0-9]{8}$/);
  assert.equal(await ensureUserCode('ana'), codeA, 'the code never changes');

  const found = await call('bia', {action: 'lookup', code: `#${codeA.toLowerCase()}`});
  assert.equal(found.user.id, 'ana');
  assert.equal(found.user.following, false);
  assert.equal((await call('ana', {action: 'lookup', code: codeA})).user, null, 'not yourself');
  assert.equal((await call('bia', {action: 'lookup', code: 'NOPE0000'})).user, null);

  await call('bia', {action: 'follow', targetId: 'ana'});
  await call('bia', {action: 'follow', targetId: 'ana'});
  const sent = await call('bia', {action: 'list', tab: 'following'});
  assert.deepEqual(sent.users.map((u) => [u.id, u.pending, u.following]), [['ana', true, false]]);

  const received = await call('ana', {action: 'list', tab: 'followers'});
  assert.equal(received.users[0].incomingRequest, true);
  const requestId = received.users[0].requestId;

  await call('ana', {action: 'accept', targetId: 'bia', requestId});
  assert.equal((await db.doc(`connections/${pairId('ana', 'bia')}`).get()).exists, false, 'one way is not a connection');
  const afterAccept = await call('bia', {action: 'list', tab: 'following'});
  assert.deepEqual(afterAccept.users.map((u) => [u.id, u.pending, u.following, u.follower]), [['ana', false, true, false]]);

  await call('ana', {action: 'follow', targetId: 'bia'});
  const back = (await call('bia', {action: 'list', tab: 'followers'})).users[0];
  await call('bia', {action: 'accept', targetId: 'ana', requestId: back.requestId});
  const pair = await db.doc(`connections/${pairId('ana', 'bia')}`).get();
  assert.deepEqual(pair.data().uids, ['ana', 'bia']);
  assert.equal(pair.data().profiles.ana.firstName, 'Ana');

  await call('ana', {action: 'removeFollower', targetId: 'bia'});
  assert.equal((await db.doc(`connections/${pairId('ana', 'bia')}`).get()).exists, false);
  await call('bia', {action: 'unfollow', targetId: 'ana'});
  assert.equal((await call('bia', {action: 'list', tab: 'following'})).users.length, 0);
});

test('cancel and decline leave nothing behind', async () => {
  await person('cai', 'Caio', 'Reis');
  await person('dani', 'Dani', 'Souza');
  await call('cai', {action: 'follow', targetId: 'dani'});
  await call('cai', {action: 'cancel', targetId: 'dani'});
  assert.equal((await call('cai', {action: 'list', tab: 'following'})).users.length, 0);
  assert.equal((await call('dani', {action: 'list', tab: 'followers'})).users.length, 0);

  await call('cai', {action: 'follow', targetId: 'dani'});
  const request = (await call('dani', {action: 'list', tab: 'followers'})).users[0];
  await call('dani', {action: 'reject', targetId: 'cai', requestId: request.requestId});
  await assert.rejects(() => call('dani', {action: 'accept', targetId: 'cai', requestId: request.requestId}));
  assert.equal((await call('cai', {action: 'list', tab: 'following'})).users.length, 0);
});

test('search needs three characters and finds by name or code', async () => {
  await person('edu', 'Eduarda', 'Melo');
  assert.deepEqual((await call('ana', {action: 'list', tab: 'following', query: 'ed'})).users, []);
  const byName = await call('ana', {action: 'list', tab: 'following', query: 'EDU'});
  assert.deepEqual(byName.users.map((u) => u.id), ['edu']);
  const code = (await db.doc('users/edu').get()).data().userCode;
  const byCode = await call('ana', {action: 'list', tab: 'following', query: `#${code.slice(0, 4).toLowerCase()}`});
  assert.ok(byCode.users.some((u) => u.id === 'edu'));
});

test('invalid actions and strangers are refused', async () => {
  await assert.rejects(() => call('ana', {action: 'follow', targetId: 'ana'}));
  await assert.rejects(() => call('ana', {action: 'follow', targetId: 'a/b'}));
  await assert.rejects(() => call('ana', {action: 'explode', targetId: 'bia'}));
  await assert.rejects(() => connections.run({auth: null, data: {action: 'list', tab: 'following'}, rawRequest: {}}));
});
