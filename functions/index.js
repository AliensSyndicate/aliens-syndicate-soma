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
// O webhook depende do segredo REVENUECAT_WEBHOOK_AUTH (Secret Manager). Só é exportado
// quando ENABLE_BILLING_WEBHOOK=1 no deploy, depois de criar o segredo e a conta RevenueCat.
if (process.env.ENABLE_BILLING_WEBHOOK === '1') {
  exports.billingWebhook = require('./revenuecat').billingWebhook;
}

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

// Histórico Plus: retenção de 30 dias e limpeza de quem saiu do grupo. Ver history.js.
exports.purgeOldHistory = onSchedule({schedule: 'every 24 hours', timeoutSeconds: 540}, async () => {
  const result = await require('./history').purgeOldHistory({db: getFirestore(), now: Date.now()});
  console.log('purgeOldHistory', JSON.stringify(result));
});
exports.onMemberDeleted = require('./history').onMemberDeleted;
exports.onFollowCreated = require('./push').onFollowCreated;
