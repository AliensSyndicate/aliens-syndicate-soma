// Push (FCM): pedidos para entrar em um grupo, pedidos para acompanhar e "Cheguei bem".
//
// - Os tokens ficam em `users/{uid}/devices/{id}` (o próprio app grava, com o
//   idioma do aparelho). O texto é localizado aqui, por aparelho.
// - Nunca viaja localização na mensagem: só o aviso.
// - Tokens inválidos são removidos ao enviar.
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {getFirestore} = require('firebase-admin/firestore');
const {getMessaging} = require('firebase-admin/messaging');

const MIN_ARRIVED_INTERVAL_MS = 2 * 60 * 1000;
const DEAD_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

const TEXTS = {
  pt: {
    joinRequest: (p) => ({title: p.group, body: `${p.name} quer entrar no grupo. Toque para aprovar ou recusar.`}),
    arrivedSafe: (p) => ({title: p.name, body: 'Cheguei bem!'}),
    followRequest: (p) => ({title: p.name, body: 'quer acompanhar sua viagem. Toque para aceitar ou recusar.'}),
  },
  en: {
    joinRequest: (p) => ({title: p.group, body: `${p.name} wants to join the group. Tap to approve or decline.`}),
    arrivedSafe: (p) => ({title: p.name, body: 'I arrived safely!'}),
    followRequest: (p) => ({title: p.name, body: 'wants to follow your trip. Tap to accept or decline.'}),
  },
  es: {
    joinRequest: (p) => ({title: p.group, body: `${p.name} quiere unirse al grupo. Toca para aprobar o rechazar.`}),
    arrivedSafe: (p) => ({title: p.name, body: '¡Llegué bien!'}),
    followRequest: (p) => ({title: p.name, body: 'quiere seguir tu viaje. Toca para aceptar o rechazar.'}),
  },
};

const lang = (locale) => {
  const l = String(locale || '').slice(0, 2).toLowerCase();
  return TEXTS[l] ? l : 'pt';
};

/** Mensagem FCM (sem token) para um tipo, idioma e plataforma. Função pura. */
function buildMessage({type, locale, platform, params, data = {}}) {
  const texts = TEXTS[lang(locale)];
  if (!texts[type]) throw new Error(`unknown push type: ${type}`);
  const {title, body} = texts[type](params);
  const message = {
    notification: {title, body},
    data: {type, ...Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)]))},
    android: {priority: 'high', notification: {channelId: type === 'joinRequest' || type === 'followRequest' ? 'requests' : 'checkIns'}},
    apns: {payload: {aps: {sound: 'default', ...(type === 'joinRequest' ? {category: 'JOIN_REQUEST'} : {})}}},
  };
  if (platform === 'ios') delete message.android;
  if (platform === 'android') delete message.apns;
  return message;
}

/** Envia [build(device)] a todos os aparelhos de [uids]. Remove tokens mortos. */
async function sendToUsers({db, messaging, uids, build}) {
  const targets = [];
  for (const uid of new Set(uids)) {
    const snap = await db.collection(`users/${uid}/devices`).get();
    snap.docs.forEach((d) => {
      const dev = d.data();
      if (typeof dev.token === 'string' && dev.token) targets.push({ref: d.ref, device: dev});
    });
  }
  if (!targets.length) return {sent: 0, removed: 0};
  const messages = targets.map((t) => ({...build(t.device), token: t.device.token}));
  const result = await messaging.sendEach(messages);
  let removed = 0;
  await Promise.all(result.responses.map(async (r, i) => {
    if (!r.success && r.error && DEAD_TOKEN_CODES.has(r.error.code)) {
      await targets[i].ref.delete();
      removed++;
    }
  }));
  return {sent: result.successCount, removed};
}

const fullName = (u) => [u?.firstName, u?.lastName].filter(Boolean).join(' ').trim() || '?';

/** Avisa todos os membros quando alguém pede para entrar. */
async function notifyJoinRequest({db, messaging, request}) {
  if (!request || request.status !== 'pending') return {sent: 0, removed: 0};
  const groupSnap = await db.doc(`groups/${request.groupId}`).get();
  if (!groupSnap.exists) return {sent: 0, removed: 0};
  const group = groupSnap.data();
  const name = fullName(request);
  return sendToUsers({
    db, messaging,
    uids: group.memberIds.filter((u) => u !== request.uid),
    build: (dev) => buildMessage({
      type: 'joinRequest', locale: dev.locale, platform: dev.platform,
      params: {name, group: group.name || ''},
      data: {groupId: request.groupId, requesterUid: request.uid},
    }),
  });
}

/** Avisa só a pessoa a ser acompanhada, quando alguém pede para acompanhá-la. */
async function notifyFollowRequest({db, messaging, groupId, follow}) {
  if (!follow || follow.status !== 'pending' || !follow.targetUid || !follow.followerUid) {
    return {sent: 0, removed: 0};
  }
  const [groupSnap, followerSnap] = await Promise.all([
    db.doc(`groups/${groupId}`).get(), db.doc(`users/${follow.followerUid}`).get(),
  ]);
  if (!groupSnap.exists) return {sent: 0, removed: 0};
  const name = fullName(followerSnap.data());
  return sendToUsers({
    db, messaging,
    uids: [follow.targetUid],
    build: (dev) => buildMessage({
      type: 'followRequest', locale: dev.locale, platform: dev.platform,
      params: {name},
      data: {groupId, fromUid: follow.followerUid},
    }),
  });
}

/**
 * "Cheguei bem": avisa os outros membros dos grupos escolhidos (ou de todos os
 * grupos da pessoa). No máximo uma vez a cada 2 minutos.
 */
async function arrivedSafe({db, messaging, uid, now, groupIds}) {
  const limitRef = db.doc(`pushLimits/${uid}`);
  const recipients = new Set();
  const usedGroups = [];
  await db.runTransaction(async (tx) => {
    const limit = await tx.get(limitRef);
    if (limit.exists && now - limit.data().arrivedAt < MIN_ARRIVED_INTERVAL_MS) {
      throw new HttpsError('resource-exhausted', 'too-soon');
    }
    tx.set(limitRef, {arrivedAt: now});
  });
  const mine = await db.collection('groups').where('memberIds', 'array-contains', uid).get();
  const wanted = Array.isArray(groupIds) && groupIds.length ? new Set(groupIds) : null;
  for (const g of mine.docs) {
    if (wanted && !wanted.has(g.id)) continue;
    usedGroups.push(g.id);
    g.data().memberIds.filter((m) => m !== uid).forEach((m) => recipients.add(m));
  }
  if (!recipients.size) return {sent: 0, groups: usedGroups.length};
  const me = await db.doc(`users/${uid}`).get();
  const name = fullName(me.exists ? me.data() : null);
  const result = await sendToUsers({
    db, messaging, uids: [...recipients],
    build: (dev) => buildMessage({
      type: 'arrivedSafe', locale: dev.locale, platform: dev.platform,
      params: {name}, data: {fromUid: uid},
    }),
  });
  return {sent: result.sent, groups: usedGroups.length};
}

const arrivedSafeCall = onCall(async (req) => {
  if (!req.auth) throw new HttpsError('unauthenticated', 'unauthenticated');
  return arrivedSafe({
    db: getFirestore(), messaging: getMessaging(), uid: req.auth.uid,
    now: Date.now(), groupIds: (req.data || {}).groupIds,
  });
});

const onJoinRequestCreated = onDocumentCreated('groupJoinRequests/{id}', (event) =>
  notifyJoinRequest({db: getFirestore(), messaging: getMessaging(), request: event.data && event.data.data()}),
);

const onFollowCreated = onDocumentCreated('groups/{groupId}/follows/{id}', (event) =>
  notifyFollowRequest({
    db: getFirestore(), messaging: getMessaging(),
    groupId: event.params.groupId, follow: event.data && event.data.data(),
  }),
);

module.exports = {
  MIN_ARRIVED_INTERVAL_MS, buildMessage, sendToUsers, notifyJoinRequest, notifyFollowRequest, arrivedSafe,
  arrivedSafeCall, onJoinRequestCreated, onFollowCreated,
};
