// Roda no emulador do Firestore (ver "npm test"). FCM é simulado.
const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();
const {notifyEvent, buildEventMessage} = require('./event_push');

function fakeMessaging() {
  const sent = [];
  return {
    sent,
    async sendEach(messages) {
      sent.push(...messages);
      return {responses: messages.map(() => ({success: true})), successCount: messages.length};
    },
  };
}

let n = 0;
async function seed() {
  const p = `evp${++n}${Math.random().toString(36).slice(2, 6)}`;
  const [ana, bia, caio] = ['ana', 'bia', 'caio'].map((u) => `${p}-${u}`);
  const gid = `${p}-g`;
  await db.doc(`groups/${gid}`).set({name: 'Família', memberIds: [ana, bia, caio]});
  await db.doc(`users/${bia}/devices/d1`).set({token: `${bia}-t`, platform: 'android', locale: 'pt-BR'});
  await db.doc(`users/${caio}/devices/d1`).set({token: `${caio}-t`, platform: 'ios', locale: 'en-US'});
  await db.doc(`users/${ana}/devices/d1`).set({token: `${ana}-t`, platform: 'android', locale: 'pt'});
  return {ana, bia, caio, gid};
}
const ev = (o) => ({createdAt: Date.now(), actorName: 'Ana', placeName: 'Escola', placeId: 'pl', ...o});

test('arrival goes only to subscribers of that place and person, with the event id as tag', async () => {
  const {ana, bia, gid} = await seed();
  await db.doc(`groups/${gid}/placeAlerts/a1`).set({subscriberUid: bia, memberUid: ana, placeId: 'pl', onArrive: true, onLeave: false});
  const m = fakeMessaging();
  await notifyEvent({db, messaging: m, groupId: gid, eventId: 'e1', event: ev({type: 'arrival', actorUid: ana})});
  assert.equal(m.sent.length, 1);
  assert.equal(m.sent[0].token, `${bia}-t`);
  assert.equal(m.sent[0].notification.title, 'Ana chegou em Escola');
  assert.equal(m.sent[0].android.notification.tag, 'e1');
  assert.equal(m.sent[0].data.eventId, 'e1');
  // departure was not subscribed
  const m2 = fakeMessaging();
  await notifyEvent({db, messaging: m2, groupId: gid, eventId: 'e2', event: ev({type: 'departure', actorUid: ana})});
  assert.equal(m2.sent.length, 0);
});

test('trip events go to every other member, localized per device, and never to the actor', async () => {
  const {ana, bia, caio, gid} = await seed();
  const m = fakeMessaging();
  await notifyEvent({db, messaging: m, groupId: gid, eventId: 'e3', event: ev({type: 'destinationDeparted', actorUid: ana})});
  assert.deepEqual(m.sent.map((x) => x.token).sort(), [`${bia}-t`, `${caio}-t`].sort());
  const byTok = Object.fromEntries(m.sent.map((x) => [x.token, x]));
  assert.equal(byTok[`${bia}-t`].notification.title, 'Ana saiu para Escola');
  assert.equal(byTok[`${caio}-t`].notification.title, 'Ana left for Escola');
  assert.equal(byTok[`${caio}-t`].apns.headers['apns-collapse-id'], 'e3');
  assert.equal(byTok[`${caio}-t`].android, undefined);
});

test('other event types, stale events and coordinates are not pushed', async () => {
  const {ana, gid} = await seed();
  const m = fakeMessaging();
  await notifyEvent({db, messaging: m, groupId: gid, eventId: 'e4', event: ev({type: 'checkIn', actorUid: ana})});
  await notifyEvent({db, messaging: m, groupId: gid, eventId: 'e5', event: ev({type: 'destinationArrived', actorUid: ana, createdAt: Date.now() - 3600000})});
  assert.equal(m.sent.length, 0);
  const msg = buildEventMessage({event: ev({type: 'arrival', coordinate: {lat: 1, lng: 2}}), eventId: 'x', groupId: 'g', groupName: 'G', locale: 'pt', platform: 'android'});
  assert.equal(JSON.stringify(msg).includes('"lat"'), false);
});
