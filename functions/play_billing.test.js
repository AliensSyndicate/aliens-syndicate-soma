const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();
const {toEvent, processToken, maxMembersOf, tokenKeyOf} = require('./play_billing');
const {DAY} = require('./billing');

const T0 = Date.UTC(2026, 6, 1);
const iso = (ms) => new Date(ms).toISOString();

/** Assinatura como a API subscriptionsv2 devolve. */
const sub = (over = {}) => ({
  subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE',
  lineItems: [{productId: 'bruci_plus_10', expiryTime: iso(T0 + 30 * DAY)}],
  externalAccountIdentifiers: {obfuscatedExternalAccountId: 'payer-1', obfuscatedExternalProfileId: 'pg1'},
  ...over,
});
/** Loja simulada: token -> assinatura. */
const store = (map) => async (token) => map[token] || null;
const at = (ms) => () => ms;

async function seedGroup(id, members) {
  await db.doc(`groups/${id}`).set({name: `Grupo ${id}`, ownerId: members[0], memberIds: members});
}
const read = async (id) => (await db.doc(`groupSubscriptions/${id}`).get()).data();

test('product ids map to known tiers only', () => {
  assert.equal(maxMembersOf('bruci_plus_10'), 10);
  assert.equal(maxMembersOf('bruci_plus_7'), null);
  assert.equal(maxMembersOf('other'), null);
});

test('purchases without payer, group, known product or period are ignored', () => {
  assert.ok(toEvent(sub(), 'tok', T0));
  assert.equal(toEvent(sub({externalAccountIdentifiers: {obfuscatedExternalAccountId: 'u'}}), 'tok', T0), null);
  assert.equal(toEvent(sub({externalAccountIdentifiers: {obfuscatedExternalProfileId: 'g'}}), 'tok', T0), null);
  assert.equal(toEvent(sub({lineItems: [{productId: 'bruci_plus_7', expiryTime: iso(T0)}]}), 'tok', T0), null);
  assert.equal(toEvent(sub({lineItems: [{productId: 'bruci_plus_10'}]}), 'tok', T0), null);
  assert.equal(toEvent(sub({subscriptionState: 'SUBSCRIPTION_STATE_PENDING'}), 'tok', T0), null);
  assert.equal(toEvent(null, 'tok', T0), null);
});

test('Play states map to billing events', () => {
  const t = (state, ctx) => toEvent(sub({subscriptionState: state, canceledStateContext: ctx}), 'tok', T0).event;
  assert.equal(t('SUBSCRIPTION_STATE_ACTIVE').type, 'RENEWAL');
  assert.equal(t('SUBSCRIPTION_STATE_IN_GRACE_PERIOD').type, 'BILLING_ISSUE');
  assert.equal(t('SUBSCRIPTION_STATE_ON_HOLD').type, 'BILLING_ISSUE');
  const c = t('SUBSCRIPTION_STATE_CANCELED', {userInitiatedCancellation: {}});
  assert.equal(c.type, 'CANCELLATION');
  assert.equal(c.voluntary, true);
  const e = t('SUBSCRIPTION_STATE_EXPIRED', {systemInitiatedCancellation: {}});
  assert.equal(e.type, 'EXPIRATION');
  assert.equal(e.voluntary, false);
});

test('purchase, billing issue and late renewal drive the group status', async () => {
  await seedGroup('pg1', ['payer-1', 'x']);
  const tokens = {tokA: sub()};
  const run = (when, uid) => processToken(db, 'tokA', {fetcher: store(tokens), now: at(when), uid});

  assert.equal((await run(T0, 'payer-1')).reason, 'applied');
  let s = await read('pg1');
  assert.equal(s.maxMembers, 10);
  assert.equal(s.ownerUid, 'payer-1');
  assert.equal(s.status, 'active');
  assert.equal(s.groupName, 'Grupo pg1');

  tokens.tokA = sub({subscriptionState: 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'});
  await run(T0 + 30 * DAY);
  s = await read('pg1');
  assert.equal(s.cancelledVoluntarily, false);
  assert.equal(s.deleteAfter, T0 + 30 * DAY + 14 * DAY);

  tokens.tokA = sub({lineItems: [{productId: 'bruci_plus_10', expiryTime: iso(T0 + 60 * DAY)}]});
  assert.equal((await run(T0 + 36 * DAY)).reason, 'applied');
  s = await read('pg1');
  assert.equal(s.status, 'active');
  assert.equal(s.paidThrough, T0 + 60 * DAY);

  // A mesma notificação processada de novo não muda nada.
  assert.equal((await run(T0 + 37 * DAY)).reason, 'duplicate');
});

test('voluntary cancellation keeps access until the paid period ends, then expires', async () => {
  await seedGroup('pg2', ['payer-1']);
  const base = {externalAccountIdentifiers: {obfuscatedExternalAccountId: 'payer-1', obfuscatedExternalProfileId: 'pg2'}};
  const tokens = {tokB: sub(base)};
  const run = (when) => processToken(db, 'tokB', {fetcher: store(tokens), now: at(when)});
  await run(T0);
  tokens.tokB = sub({...base, subscriptionState: 'SUBSCRIPTION_STATE_CANCELED',
    canceledStateContext: {userInitiatedCancellation: {}}});
  await run(T0 + 5 * DAY);
  let s = await read('pg2');
  assert.equal(s.cancelledVoluntarily, true);
  assert.equal(s.status, 'active');
  assert.equal(s.activeUntil, T0 + 30 * DAY);

  tokens.tokB = sub({...base, subscriptionState: 'SUBSCRIPTION_STATE_EXPIRED',
    canceledStateContext: {userInitiatedCancellation: {}}});
  await run(T0 + 31 * DAY);
  s = await read('pg2');
  assert.equal(s.status, 'inactive');
});

test('a purchase for a group the payer does not belong to (or that does not exist) is ignored', async () => {
  await seedGroup('pg3', ['someone']);
  const own = (g) => ({externalAccountIdentifiers: {obfuscatedExternalAccountId: 'payer-1', obfuscatedExternalProfileId: g}});
  const r = await processToken(db, 'tokC', {fetcher: store({tokC: sub(own('pg3'))}), now: at(T0)});
  assert.equal(r.reason, 'not-member');
  assert.equal((await db.doc('groupSubscriptions/pg3').get()).exists, false);
  const none = await processToken(db, 'tokD', {fetcher: store({tokD: sub(own('pg-nao-existe'))}), now: at(T0)});
  assert.equal(none.reason, 'not-member');
});

test('only the account that bought can claim a token, and only the payer changes a group', async () => {
  await seedGroup('pg4', ['payer-4', 'intruso']);
  const mk = (uid, extra = {}) => sub({
    externalAccountIdentifiers: {obfuscatedExternalAccountId: uid, obfuscatedExternalProfileId: 'pg4'}, ...extra,
  });
  const wrong = await processToken(db, 'tokE', {fetcher: store({tokE: mk('payer-4')}), now: at(T0), uid: 'intruso'});
  assert.equal(wrong.reason, 'wrong-account');
  assert.equal(await read('pg4'), undefined);

  await processToken(db, 'tokE', {fetcher: store({tokE: mk('payer-4')}), now: at(T0), uid: 'payer-4'});
  const r = await processToken(db, 'tokF', {
    fetcher: store({tokF: mk('intruso', {lineItems: [{productId: 'bruci_plus_50', expiryTime: iso(T0 + 90 * DAY)}]})}),
    now: at(T0 + DAY),
  });
  assert.equal(r.reason, 'not-payer');
  assert.equal((await read('pg4')).maxMembers, 10);
});

test('unknown tokens and failed verification are reported, not applied', async () => {
  const r = await processToken(db, 'nada', {fetcher: store({}), now: at(T0)});
  assert.deepEqual(r, {ok: false, reason: 'unknown-token'});
});

test('an upgrade switches to the new token; events of the replaced token cannot shorten the period', async () => {
  await seedGroup('pg5', ['payer-5']);
  const own = {obfuscatedExternalAccountId: 'payer-5', obfuscatedExternalProfileId: 'pg5'};
  const tokens = {
    old: sub({externalAccountIdentifiers: own}),
  };
  const run = (token, when) => processToken(db, token, {fetcher: store(tokens), now: at(when)});
  await run('old', T0);

  // Upgrade para 50 vagas: token novo ligado ao antigo; o antigo expira em seguida.
  tokens.new = sub({
    externalAccountIdentifiers: own,
    linkedPurchaseToken: 'old',
    lineItems: [{productId: 'bruci_plus_50', expiryTime: iso(T0 + 40 * DAY)}],
  });
  assert.equal((await run('new', T0 + 10 * DAY)).reason, 'applied');
  let s = await read('pg5');
  assert.equal(s.maxMembers, 50);
  assert.equal(s.currentToken, tokenKeyOf('new'));
  assert.equal(s.paidThrough, T0 + 40 * DAY);

  tokens.old = sub({
    externalAccountIdentifiers: own,
    subscriptionState: 'SUBSCRIPTION_STATE_EXPIRED',
    canceledStateContext: {replacementCancellation: {}},
    lineItems: [{productId: 'bruci_plus_10', expiryTime: iso(T0 + 10 * DAY)}],
  });
  assert.equal((await run('old', T0 + 11 * DAY)).reason, 'superseded');
  s = await read('pg5');
  assert.equal(s.maxMembers, 50);
  assert.equal(s.paidThrough, T0 + 40 * DAY);
  assert.equal(s.status, 'active');
});

test('a fresh subscription after the old one lapsed takes over the group', async () => {
  await seedGroup('pg6', ['payer-6']);
  const own = {obfuscatedExternalAccountId: 'payer-6', obfuscatedExternalProfileId: 'pg6'};
  const tokens = {first: sub({externalAccountIdentifiers: own})};
  const run = (token, when) => processToken(db, token, {fetcher: store(tokens), now: at(when)});
  await run('first', T0);
  tokens.second = sub({
    externalAccountIdentifiers: own,
    lineItems: [{productId: 'bruci_plus_20', expiryTime: iso(T0 + 100 * DAY)}],
  });
  assert.equal((await run('second', T0 + 70 * DAY)).reason, 'applied');
  const s = await read('pg6');
  assert.equal(s.maxMembers, 20);
  assert.equal(s.currentToken, tokenKeyOf('second'));
});
