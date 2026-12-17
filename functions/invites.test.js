// Roda no emulador do Firestore (ver "npm test").
const test = require('node:test');
const assert = require('node:assert/strict');

process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.GCLOUD_PROJECT ||= 'demo-bruci';

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
initializeApp({projectId: 'demo-bruci'});
const db = getFirestore();

const inv = require('./invites');

const NOW = Date.UTC(2026, 5, 1);
const HOUR = 3600 * 1000;
const DAY = 24 * HOUR;

let n = 0;
/** Grupo novo e isolado dos outros testes (ids únicos). */
async function seedGroup({members = ['i-ana', 'i-bia'], sub = null} = {}) {
  const gid = `inv-g${++n}-${Math.random().toString(36).slice(2, 7)}`;
  await db.doc(`groups/${gid}`).set({name: 'Família', ownerId: members[0], memberIds: members});
  for (const u of members) await db.doc(`groups/${gid}/members/${u}`).set({uid: u, groupId: gid});
  await db.doc('users/i-ana').set({firstName: 'Ana', lastName: 'A'});
  await db.doc('users/i-eve').set({firstName: 'Eve', lastName: 'E', photoUrl: null});
  await db.doc('users/i-fox').set({firstName: 'Fox', lastName: 'F'});
  if (sub) await db.doc(`groupSubscriptions/${gid}`).set(sub);
  return gid;
}
const code = async (p) => p.then(() => null, (e) => e.message);

test('token is 256-bit, urlsafe and only its hash is stored', async () => {
  const gid = await seedGroup();
  const {token, inviteId, expiresAt} = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  assert.ok(inv.isToken(token));
  assert.equal(inviteId, inv.hashToken(token));
  assert.equal(expiresAt, NOW + 7 * DAY);
  const stored = (await db.doc(`groupInvites/${inviteId}`).get()).data();
  assert.equal(JSON.stringify(stored).includes(token), false, 'the token itself never reaches the database');
  assert.notEqual(inv.newToken(), inv.newToken());
});

test('only members create invites; ttl is bounded', async () => {
  const gid = await seedGroup();
  assert.equal(await code(inv.create({db, uid: 'i-eve', now: NOW, groupId: gid})), 'not-member');
  const long = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid, ttlMs: 999 * DAY});
  assert.equal(long.expiresAt, NOW + 30 * DAY);
  const short = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid, ttlMs: 1});
  assert.equal(short.expiresAt, NOW + HOUR);
});

test('limits active invites per group', async () => {
  const gid = await seedGroup();
  for (let i = 0; i < inv.LIMITS.maxActiveInvitesPerGroup; i++) {
    await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  }
  assert.equal(await code(inv.create({db, uid: 'i-ana', now: NOW, groupId: gid})), 'too-many-invites');
});

test('link flow: preview, request, any member approves, joiner shares nothing', async () => {
  const gid = await seedGroup();
  const {token} = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});

  const p = await inv.preview({db, uid: 'i-eve', now: NOW + HOUR, token});
  assert.equal(p.groupName, 'Família');
  assert.equal(p.memberCount, 2);
  assert.equal(p.inviterName, 'Ana');
  assert.equal(p.alreadyMember, false);
  assert.equal(Object.keys(p).includes('groupId'), false, 'the preview does not leak ids or members');

  assert.deepEqual(await inv.request({db, uid: 'i-eve', now: NOW + HOUR, token}), {status: 'pending'});
  // repetir é inofensivo
  assert.deepEqual(await inv.request({db, uid: 'i-eve', now: NOW + HOUR, token}), {status: 'pending'});
  assert.equal((await inv.preview({db, uid: 'i-eve', now: NOW + HOUR, token})).pending, true);

  // Não entrou sozinha.
  assert.equal((await db.doc(`groups/${gid}`).get()).data().memberIds.includes('i-eve'), false);
  // Quem não é membro não decide.
  assert.equal(await code(inv.decide({db, uid: 'i-fox', now: NOW, groupId: gid, requesterUid: 'i-eve', approve: true})), 'not-member');

  // Outro membro (não o criador do convite) aprova.
  await inv.decide({db, uid: 'i-bia', now: NOW + 2 * HOUR, groupId: gid, requesterUid: 'i-eve', approve: true});
  const group = (await db.doc(`groups/${gid}`).get()).data();
  assert.ok(group.memberIds.includes('i-eve'));
  const member = (await db.doc(`groups/${gid}/members/i-eve`).get()).data();
  assert.equal(member.sharingLocation, false);
  assert.equal(member.firstName, 'Eve');
  assert.equal(member.location, null);
  assert.equal((await db.doc(`groupJoinRequests/${gid}_i-eve`).get()).data().status, 'approved');
  // A mesma solicitação não é decidida duas vezes.
  assert.equal(await code(inv.decide({db, uid: 'i-ana', now: NOW, groupId: gid, requesterUid: 'i-eve', approve: true})), 'request-not-found');
  assert.equal(await code(inv.request({db, uid: 'i-eve', now: NOW, token})), 'already-member');
});

test('reject, and a rejected person waits before asking again', async () => {
  const gid = await seedGroup();
  const {token} = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  await inv.request({db, uid: 'i-eve', now: NOW, token});
  await inv.decide({db, uid: 'i-ana', now: NOW + HOUR, groupId: gid, requesterUid: 'i-eve', approve: false});
  assert.equal((await db.doc(`groups/${gid}`).get()).data().memberIds.includes('i-eve'), false);
  assert.equal(await code(inv.request({db, uid: 'i-eve', now: NOW + 2 * HOUR, token})), 'request-rejected');
  assert.deepEqual(await inv.request({db, uid: 'i-eve', now: NOW + 26 * HOUR, token}), {status: 'pending'});
});

test('expired and revoked links stop working', async () => {
  const gid = await seedGroup();
  const a = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid, ttlMs: HOUR});
  assert.equal(await code(inv.preview({db, uid: 'i-eve', now: NOW + 2 * HOUR, token: a.token})), 'invite-expired');
  assert.equal(await code(inv.request({db, uid: 'i-eve', now: NOW + 2 * HOUR, token: a.token})), 'invite-expired');

  const b = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  await inv.revoke({db, uid: 'i-bia', now: NOW + 1000, groupId: gid, inviteId: b.inviteId});
  assert.equal(await code(inv.preview({db, uid: 'i-eve', now: NOW + 2000, token: b.token})), 'invite-revoked');
  assert.equal(await code(inv.request({db, uid: 'i-eve', now: NOW + 2000, token: b.token})), 'invite-revoked');
  // só membros revogam, e só convites do próprio grupo
  assert.equal(await code(inv.revoke({db, uid: 'i-eve', now: NOW, groupId: gid, inviteId: b.inviteId})), 'not-member');
  const other = await seedGroup();
  assert.equal(await code(inv.revoke({db, uid: 'i-ana', now: NOW, groupId: other, inviteId: b.inviteId})), 'invite-invalid');
});

test('guessing tokens finds nothing', async () => {
  assert.equal(await code(inv.preview({db, uid: 'i-eve', now: NOW, token: 'x'.repeat(43)})), 'invite-invalid');
  assert.equal(await code(inv.preview({db, uid: 'i-eve', now: NOW, token: 'curto'})), 'invite-invalid');
  assert.equal(await code(inv.preview({db, uid: 'i-eve', now: NOW, token: {$ne: 1}})), 'invite-invalid');
});

test('capacity is enforced on a Plus group until an upgrade is confirmed by billing', async () => {
  const sub = {ownerUid: 'i-ana', maxMembers: 3, activeUntil: NOW + 5 * DAY, deleteAfter: NOW + 12 * DAY};
  const gid = await seedGroup({members: ['i-ana', 'i-bia'], sub});
  const {token} = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  await inv.request({db, uid: 'i-eve', now: NOW, token});
  assert.equal(await code(inv.request({db, uid: 'i-fox', now: NOW, token})), 'group-full');
  assert.equal((await inv.preview({db, uid: 'i-fox', now: NOW, token})).full, true);
  await db.doc(`groupSubscriptions/${gid}`).update({maxMembers: 5});
  await inv.request({db, uid: 'i-fox', now: NOW, token});
  assert.equal((await db.doc(`groups/${gid}`).get()).data().memberIds.length, 4);
});

test('an inactive Plus group takes no invites, requests or approvals', async () => {
  const gid = await seedGroup({sub: {ownerUid: 'i-ana', maxMembers: 5, activeUntil: NOW - 1, deleteAfter: NOW + DAY}});
  assert.equal(await code(inv.create({db, uid: 'i-ana', now: NOW, groupId: gid})), 'group-inactive');
});

test('cancel removes only the own pending request; deleting the group purges invites', async () => {
  const gid = await seedGroup();
  const {token} = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  await inv.request({db, uid: 'i-eve', now: NOW, token});
  await inv.cancel({db, uid: 'i-eve', token});
  assert.equal((await db.doc(`groupJoinRequests/${gid}_i-eve`).get()).exists, false);
  await inv.request({db, uid: 'i-eve', now: NOW, token});
  await inv.purgeGroup(db, gid);
  assert.equal((await db.collection('groupInvites').where('groupId', '==', gid).get()).size, 0);
  assert.equal((await db.collection('groupJoinRequests').where('groupId', '==', gid).get()).size, 0);
});

test('Plus group: only the payer manages links; a valid link joins automatically', async () => {
  const gid = await seedGroup({
    members: ['i-ana', 'i-bia'],
    sub: {ownerUid: 'i-ana', maxMembers: 5, activeUntil: NOW + 10 * DAY, deleteAfter: NOW + 20 * DAY},
  });
  assert.equal(await code(inv.create({db, uid: 'i-bia', now: NOW, groupId: gid})), 'not-admin');
  const {token, inviteId} = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  assert.equal((await inv.preview({db, uid: 'i-eve', now: NOW, token})).autoJoin, true);

  const r = await inv.request({db, uid: 'i-eve', now: NOW, token});
  assert.equal(r.status, 'approved');
  const g = (await db.doc(`groups/${gid}`).get()).data();
  assert.ok(g.memberIds.includes('i-eve'));
  const m = (await db.doc(`groups/${gid}/members/i-eve`).get()).data();
  assert.equal(m.sharingLocation, false, 'the joiner shares nothing until they choose to');
  assert.equal((await db.doc(`groupJoinRequests/${gid}_i-eve`).get()).data().status, 'approved');

  assert.equal(await code(inv.revoke({db, uid: 'i-bia', now: NOW, groupId: gid, inviteId})), 'not-admin');
  await inv.revoke({db, uid: 'i-ana', now: NOW, groupId: gid, inviteId});
  assert.equal(await code(inv.request({db, uid: 'i-fox', now: NOW, token})), 'invite-revoked');
});

test('Plus group: the link stops at the contracted capacity', async () => {
  const gid = await seedGroup({
    members: ['i-ana', 'i-bia'],
    sub: {ownerUid: 'i-ana', maxMembers: 2, activeUntil: NOW + 10 * DAY, deleteAfter: NOW + 20 * DAY},
  });
  const {token} = await inv.create({db, uid: 'i-ana', now: NOW, groupId: gid});
  assert.equal(await code(inv.request({db, uid: 'i-eve', now: NOW, token})), 'group-full');
});

test('Plus group: a request left pending can only be decided by the payer', async () => {
  const gid = await seedGroup({members: ['i-ana', 'i-bia']});
  const {token} = await inv.create({db, uid: 'i-bia', now: NOW, groupId: gid});
  await inv.request({db, uid: 'i-eve', now: NOW, token}); // still a common group: pending
  await db.doc(`groupSubscriptions/${gid}`).set({ownerUid: 'i-ana', maxMembers: 10, activeUntil: NOW + 10 * DAY, deleteAfter: NOW + 20 * DAY});
  assert.equal(await code(inv.decide({db, uid: 'i-bia', now: NOW, groupId: gid, requesterUid: 'i-eve', approve: true})), 'not-admin');
  assert.deepEqual(await inv.decide({db, uid: 'i-ana', now: NOW, groupId: gid, requesterUid: 'i-eve', approve: true}), {status: 'approved'});
});
