const {initializeApp} = require('firebase-admin/app');

initializeApp();

// Connections: search by code/QR, follow requests, followers and the mutual
// `connections/{pair}` documents that groups read. See connections.js.
exports.connections = require('./connections').connections;
exports.onUserWritten = require('./user_codes').onUserWritten;

// Convites de grupo por link/QR (token com hash, expiração, revogação, aprovação).
exports.invites = require('./invites').invites;
exports.onGroupDeleted = require('./invites').onGroupDeleted;

// Push (FCM): pedido para entrar e "Cheguei bem". Ver push.js.
exports.arrivedSafe = require('./push').arrivedSafeCall;
exports.onJoinRequestCreated = require('./push').onJoinRequestCreated;

// Grupos Plus: webhook de cobrança (RevenueCat) e varredura agendada que exclui
// grupos DELETADOS com revalidação transacional. Ver billing.js e group_cleanup.js.
exports.billingWebhook = require('./revenuecat').billingWebhook;

const {onSchedule} = require('firebase-functions/v2/scheduler');
const {getFirestore} = require('firebase-admin/firestore');
const {getStorage} = require('firebase-admin/storage');
const {sweepDeletedGroups} = require('./group_cleanup');

exports.cleanupDeletedGroups = onSchedule({schedule: 'every 60 minutes', timeoutSeconds: 540}, async () => {
  const bucket = getStorage().bucket();
  const result = await sweepDeletedGroups({
    db: getFirestore(),
    now: Date.now(),
    deleteFiles: (groupId) => bucket.deleteFiles({prefix: `groups/${groupId}`}),
  });
  console.log('cleanupDeletedGroups', JSON.stringify(result));
});
