// Push (FCM) dos eventos de grupo: chegada/saída em lugares com alerta e avisos do
// Modo Destino. Existe para que o aviso chegue com o app fechado; com o app vivo o
// `AlertDispatcher` também mostra a notificação local. Os dois usam o mesmo
// identificador (`tag` no Android, `apns-collapse-id` no iOS = id do evento), então
// o sistema mostra uma só.
// Sem coordenadas na mensagem: só texto e ids.
const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {getFirestore} = require('firebase-admin/firestore');
const {getMessaging} = require('firebase-admin/messaging');
const {sendToUsers} = require('./push');

const TEXTS = {
  pt: {
    arrival: (n, p) => `${n} chegou em ${p}`,
    departure: (n, p) => `${n} saiu de ${p}`,
    destinationDeparted: (n, p) => `${n} saiu para ${p}`,
    destinationArrived: (n, p) => `${n} chegou em ${p}`,
    destinationEnded: (n, p) => `${n} encerrou a viagem para ${p}`,
    destinationStopped: (n, p) => `${n} está parado(a) há um tempo no caminho para ${p}`,
    destinationDelayed: (n, p) => `${n} ainda não chegou em ${p}`,
  },
  en: {
    arrival: (n, p) => `${n} arrived at ${p}`,
    departure: (n, p) => `${n} left ${p}`,
    destinationDeparted: (n, p) => `${n} left for ${p}`,
    destinationArrived: (n, p) => `${n} arrived at ${p}`,
    destinationEnded: (n, p) => `${n} ended the trip to ${p}`,
    destinationStopped: (n, p) => `${n} has been stopped for a while on the way to ${p}`,
    destinationDelayed: (n, p) => `${n} has not arrived at ${p} yet`,
  },
  es: {
    arrival: (n, p) => `${n} ha llegado a ${p}`,
    departure: (n, p) => `${n} ha salido de ${p}`,
    destinationDeparted: (n, p) => `${n} salió hacia ${p}`,
    destinationArrived: (n, p) => `${n} llegó a ${p}`,
    destinationEnded: (n, p) => `${n} terminó el viaje a ${p}`,
    destinationStopped: (n, p) => `${n} lleva un rato detenido(a) de camino a ${p}`,
    destinationDelayed: (n, p) => `${n} aún no ha llegado a ${p}`,
  },
};
const PLACE_TYPES = new Set(['arrival', 'departure']);
const TRIP_TYPES = new Set(['destinationDeparted', 'destinationArrived', 'destinationEnded', 'destinationStopped', 'destinationDelayed']);

const lang = (locale) => {
  const l = String(locale || '').slice(0, 2).toLowerCase();
  return TEXTS[l] ? l : 'pt';
};

/** Quem recebe: assinantes do alerta do lugar (chegada/saída) ou todos os outros membros (viagem). */
async function recipientsOf({db, groupId, event}) {
  const groupSnap = await db.doc(`groups/${groupId}`).get();
  if (!groupSnap.exists) return {uids: [], group: null};
  const group = groupSnap.data();
  if (TRIP_TYPES.has(event.type)) {
    return {uids: group.memberIds.filter((u) => u !== event.actorUid), group};
  }
  if (!event.placeId) return {uids: [], group};
  const alerts = await db.collection(`groups/${groupId}/placeAlerts`)
    .where('memberUid', '==', event.actorUid).where('placeId', '==', event.placeId).get();
  const flag = event.type === 'arrival' ? 'onArrive' : 'onLeave';
  const uids = alerts.docs.map((d) => d.data())
    .filter((a) => a[flag] === true && a.subscriberUid !== event.actorUid && group.memberIds.includes(a.subscriberUid))
    .map((a) => a.subscriberUid);
  return {uids, group};
}

/** Mensagem FCM (sem token) de um evento. Função pura. */
function buildEventMessage({event, eventId, groupId, groupName, locale, platform}) {
  const body = TEXTS[lang(locale)][event.type](event.actorName || '?', event.placeName || '');
  const message = {
    notification: {title: body, body: groupName || ''},
    data: {type: 'event', eventType: event.type, groupId, eventId},
    android: {priority: 'high', notification: {channelId: 'placeAlerts', tag: eventId}},
    apns: {headers: {'apns-collapse-id': eventId}, payload: {aps: {sound: 'default'}}},
  };
  if (platform === 'ios') delete message.android;
  if (platform === 'android') delete message.apns;
  return message;
}

async function notifyEvent({db, messaging, groupId, eventId, event}) {
  if (!event || (!PLACE_TYPES.has(event.type) && !TRIP_TYPES.has(event.type))) return {sent: 0, removed: 0};
  // Só eventos recentes: evita push de reprocessamento.
  if (typeof event.createdAt === 'number' && Date.now() - event.createdAt > 10 * 60 * 1000) return {sent: 0, removed: 0};
  const {uids, group} = await recipientsOf({db, groupId, event});
  if (!uids.length) return {sent: 0, removed: 0};
  return sendToUsers({
    db, messaging, uids,
    build: (dev) => buildEventMessage({
      event, eventId, groupId, groupName: group.name || '', locale: dev.locale, platform: dev.platform,
    }),
  });
}

const onEventCreated = onDocumentCreated('groups/{groupId}/events/{id}', (event) =>
  notifyEvent({
    db: getFirestore(), messaging: getMessaging(),
    groupId: event.params.groupId, eventId: event.params.id, event: event.data && event.data.data(),
  }),
);

module.exports = {buildEventMessage, notifyEvent, recipientsOf, onEventCreated};
