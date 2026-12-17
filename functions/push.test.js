// Roda no emulador do Firestore (ver "npm test"). FCM é simulado.
const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();

const push = require('./push');

/** FCM falso: guarda o que foi enviado e pode "recusar" tokens. */
function fakeMessaging(dead = []) {
  const sent = [];
  return {
    sent,
    async sendEach(messages) {
      sent.push(...messages);
      const responses = messages.map((m) => (dead.includes(m.token)
        ? {success: false, error: {code: 'messaging/registration-token-not-registered'}}
        : {success: true}));
      return {responses, successCount: responses.filter((r) => r.success).length};
    },
  };
}

let n = 0;
async function seed() {
  const p = `pu${++n}${Math.random().toString(36).slice(2, 6)}`;
  const [ana, bia, caio, out] = ['ana', 'bia', 'caio', 'out'].map((u) => `${p}-${u}`);
  const gid = `${p}-g`;
  await db.doc(`groups/${gid}`).set({name: 'Família', memberIds: [ana, bia, caio]});
  await db.doc(`users/${ana}`).set({firstName: 'Ana', lastName: 'Silva'});
  await db.doc(`users/${bia}/devices/d1`).set({token: `${bia}-t1`, platform: 'android', locale: 'pt-BR'});
  await db.doc(`users/${bia}/devices/d2`).set({token: `${bia}-t2`, platform: 'ios', locale: 'en-US'});
  await db.doc(`users/${caio}/devices/d1`).set({token: `${caio}-t1`, platform: 'android', locale: 'es-ES'});
  await db.doc(`users/${ana}/devices/d1`).set({token: `${ana}-t1`, platform: 'android', locale: 'pt'});
  await db.doc(`users/${out}/devices/d1`).set({token: `${out}-t1`, platform: 'android', locale: 'pt'});
  return {ana, bia, caio, out, gid};
}

test('messages are localized and carry no location', () => {
  const pt = push.buildMessage({type: 'arrivedSafe', locale: 'pt-BR', platform: 'android', params: {name: 'Ana'}});
  assert.equal(pt.notification.body, 'Cheguei bem!');
  assert.equal(pt.apns, undefined);
  const en = push.buildMessage({type: 'arrivedSafe', locale: 'en-US', platform: 'ios', params: {name: 'Ana'}});
  assert.equal(en.notification.body, 'I arrived safely!');
  assert.equal(en.android, undefined);
  const es = push.buildMessage({type: 'arrivedSafe', locale: 'es', platform: 'android', params: {name: 'Ana'}});
  assert.equal(es.notification.body, '¡Llegué bien!');
  const unknown = push.buildMessage({type: 'arrivedSafe', locale: 'xx', platform: 'android', params: {name: 'A'}});
  assert.equal(unknown.notification.body, 'Cheguei bem!', 'falls back to Portuguese');
  const join = push.buildMessage({type: 'joinRequest', locale: 'en', platform: 'ios', params: {name: 'Eve', group: 'Fam'}, data: {groupId: 'g'}});
  assert.equal(join.apns.payload.aps.category, 'JOIN_REQUEST');
  assert.equal(join.data.groupId, 'g');
  assert.equal(JSON.stringify(join).toLowerCase().includes('lat'), false);
  assert.throws(() => push.buildMessage({type: 'nope', locale: 'pt', platform: 'ios', params: {}}));
});

test('a join request notifies every member (not the requester), each in their language', async () => {
  const {ana, bia, caio, out, gid} = await seed();
  const messaging = fakeMessaging();
  const r = await push.notifyJoinRequest({
    db, messaging,
    request: {groupId: gid, uid: out, firstName: 'Eve', lastName: 'Lima', status: 'pending'},
  });
  assert.equal(r.sent, 4); // ana(1) + bia(2) + caio(1)
  const tokens = messaging.sent.map((m) => m.token).sort();
  assert.deepEqual(tokens, [`${ana}-t1`, `${bia}-t1`, `${bia}-t2`, `${caio}-t1`].sort());
  const byToken = Object.fromEntries(messaging.sent.map((m) => [m.token, m]));
  assert.match(byToken[`${bia}-t1`].notification.body, /quer entrar/);
  assert.match(byToken[`${bia}-t2`].notification.body, /wants to join/);
  assert.match(byToken[`${caio}-t1`].notification.body, /quiere unirse/);
  assert.equal(byToken[`${ana}-t1`].data.requesterUid, out);
  assert.equal(messaging.sent.some((m) => m.token === `${out}-t1`), false, 'the requester is not a member yet');
});

test('a follow request reaches only the person being followed, in their language, without location', async () => {
  const {ana, bia, caio, gid} = await seed();
  const messaging = fakeMessaging();
  const r = await push.notifyFollowRequest({
    db, messaging, groupId: gid, follow: {followerUid: ana, targetUid: bia, status: 'pending'},
  });
  assert.equal(r.sent, 2);
  assert.deepEqual(messaging.sent.map((m) => m.token).sort(), [`${bia}-t1`, `${bia}-t2`].sort());
  const pt = messaging.sent.find((m) => m.token === `${bia}-t1`);
  assert.match(pt.notification.body, /acompanhar sua viagem/);
  assert.equal(pt.notification.title, 'Ana Silva');
  assert.equal(pt.data.type, 'followRequest');
  assert.equal(JSON.stringify(pt).toLowerCase().includes('lat'), false);
  assert.equal(messaging.sent.some((m) => m.token === `${caio}-t1`), false);
  // an answered request or an unknown group do not notify
  assert.equal((await push.notifyFollowRequest({db, messaging, groupId: gid, follow: {followerUid: ana, targetUid: bia, status: 'approved'}})).sent, 0);
  assert.equal((await push.notifyFollowRequest({db, messaging, groupId: 'nope', follow: {followerUid: ana, targetUid: bia, status: 'pending'}})).sent, 0);
});

test('only pending requests notify; unknown groups are ignored', async () => {
  const {gid, out} = await seed();
  const messaging = fakeMessaging();
  assert.deepEqual(await push.notifyJoinRequest({db, messaging, request: {groupId: gid, uid: out, status: 'approved'}}), {sent: 0, removed: 0});
  assert.deepEqual(await push.notifyJoinRequest({db, messaging, request: {groupId: 'nao-existe', uid: out, status: 'pending'}}), {sent: 0, removed: 0});
  assert.equal(messaging.sent.length, 0);
});

test('dead tokens are removed after a failed send', async () => {
  const {bia, caio, gid, out} = await seed();
  const messaging = fakeMessaging([`${bia}-t2`]);
  const r = await push.notifyJoinRequest({db, messaging, request: {groupId: gid, uid: out, firstName: 'E', status: 'pending'}});
  assert.equal(r.removed, 1);
  assert.equal((await db.doc(`users/${bia}/devices/d2`).get()).exists, false);
  assert.equal((await db.doc(`users/${bia}/devices/d1`).get()).exists, true);
  assert.equal((await db.doc(`users/${caio}/devices/d1`).get()).exists, true);
});

test('"arrived safe" reaches the other members of my groups only, with no location', async () => {
  const {ana, bia, caio, out} = await seed();
  const messaging = fakeMessaging();
  const NOW = Date.UTC(2026, 5, 1, 12);
  const r = await push.arrivedSafe({db, messaging, uid: ana, now: NOW});
  assert.equal(r.groups, 1);
  const tokens = messaging.sent.map((m) => m.token).sort();
  assert.deepEqual(tokens, [`${bia}-t1`, `${bia}-t2`, `${caio}-t1`].sort());
  assert.equal(messaging.sent.every((m) => m.token !== `${out}-t1` && m.token !== `${ana}-t1`), true);
  assert.match(messaging.sent[0].notification.title, /Ana Silva/);
  assert.equal(messaging.sent[0].data.fromUid, ana);
});

test('"arrived safe" can target a subset of groups and is rate limited', async () => {
  const {ana, gid} = await seed();
  const messaging = fakeMessaging();
  const NOW = Date.UTC(2026, 5, 1, 12);
  const none = await push.arrivedSafe({db, messaging, uid: ana, now: NOW, groupIds: ['outro-grupo']});
  assert.equal(none.sent, 0);
  // a tentativa acima já consumiu o intervalo
  await assert.rejects(push.arrivedSafe({db, messaging, uid: ana, now: NOW + 1000, groupIds: [gid]}), /too-soon/);
  const later = await push.arrivedSafe({db, messaging, uid: ana, now: NOW + push.MIN_ARRIVED_INTERVAL_MS + 1, groupIds: [gid]});
  assert.equal(later.groups, 1);
  assert.ok(later.sent > 0);
});
