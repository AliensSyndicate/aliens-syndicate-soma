// Convites por link/QR para grupos.
//
// - O token tem 256 bits aleatórios e só é devolvido uma vez, na criação. O
//   banco guarda apenas o SHA-256 (id do documento): quem lê o banco não
//   reconstrói links.
// - Grupo comum (sem administrador): entrar por link NUNCA adiciona sozinho;
//   gera uma solicitação que qualquer membro aprova ou recusa.
// - Grupo Plus: só o titular (pagante) cria/revoga links e decide solicitações;
//   link válido + vaga = entrada automática, sem aprovação adicional (spec, seção 6).
// - Quem entra começa sem compartilhar nada.
// - Capacidade e situação de cobrança (grupo Plus inativo) são revalidadas
//   sempre no servidor, dentro de transação.
const crypto = require('node:crypto');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentDeleted} = require('firebase-functions/v2/firestore');
const {getFirestore, FieldValue} = require('firebase-admin/firestore');

const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
/** Parâmetros configuráveis (não validados em campo). */
const LIMITS = Object.freeze({
  defaultTtlMs: 7 * DAY,
  maxTtlMs: 30 * DAY,
  maxActiveInvitesPerGroup: 10,
  maxPendingRequestsPerGroup: 50,
  rejectedCooldownMs: DAY,
  freeCapacity: 51,
});

const TOKEN_PATTERN = /^[A-Za-z0-9_-]{43}$/;
const newToken = () => crypto.randomBytes(32).toString('base64url');
const hashToken = (token) => crypto.createHash('sha256').update(token).digest('hex');
const isToken = (t) => typeof t === 'string' && TOKEN_PATTERN.test(t);

/** 'active' | 'expired' | 'revoked' */
function inviteState(invite, now) {
  if (invite.revokedAt) return 'revoked';
  if (now >= invite.expiresAt) return 'expired';
  return 'active';
}

const fail = (code, reason) => new HttpsError(code, reason);
const requestId = (groupId, uid) => `${groupId}_${uid}`;
const str = (v) => (typeof v === 'string' ? v : '');

/** Grupo existente e utilizável (sem assinatura = grupo gratuito). Devolve a capacidade. */
async function loadGroup(tx, db, groupId, now) {
  const [groupSnap, subSnap] = await Promise.all([
    tx.get(db.doc(`groups/${groupId}`)),
    tx.get(db.doc(`groupSubscriptions/${groupId}`)),
  ]);
  if (!groupSnap.exists) throw fail('not-found', 'group-unavailable');
  const group = groupSnap.data();
  let capacity = LIMITS.freeCapacity;
  if (subSnap.exists) {
    const sub = subSnap.data();
    if (!(sub.activeUntil > now)) throw fail('failed-precondition', 'group-inactive');
    capacity = Number(sub.maxMembers) || LIMITS.freeCapacity;
  }
  return {group, capacity, ref: groupSnap.ref, plus: subSnap.exists ? subSnap.data() : null};
}

/** Em grupo Plus só o titular administra; em grupo comum, qualquer membro. */
function assertCanManage(group, plus, uid) {
  if (!group.memberIds.includes(uid)) throw fail('permission-denied', 'not-member');
  if (plus && plus.ownerUid !== uid) throw fail('permission-denied', 'not-admin');
}

/** Cria o integrante (sem compartilhar nada) e o inclui no grupo. */
function addMember(tx, db, groupRef, groupId, person, now) {
  tx.update(groupRef, {memberIds: FieldValue.arrayUnion(person.uid)});
  tx.set(db.doc(`groups/${groupId}/members/${person.uid}`), {
    uid: person.uid,
    groupId,
    firstName: person.firstName,
    lastName: person.lastName,
    photoUrl: person.photoUrl ?? null,
    sharingLocation: false,
    location: null,
    liveWatchUntil: null,
    joinedAt: now,
  });
}

async function loadInvite(tx, db, token, now) {
  if (!isToken(token)) throw fail('not-found', 'invite-invalid');
  const snap = await tx.get(db.doc(`groupInvites/${hashToken(token)}`));
  if (!snap.exists) throw fail('not-found', 'invite-invalid');
  const invite = snap.data();
  const state = inviteState(invite, now);
  if (state === 'revoked') throw fail('failed-precondition', 'invite-revoked');
  if (state === 'expired') throw fail('failed-precondition', 'invite-expired');
  return {invite, id: snap.id};
}

async function create({db, uid, now, groupId, ttlMs}) {
  if (!str(groupId)) throw fail('invalid-argument', 'invalid');
  const ttl = Math.min(Math.max(Number(ttlMs) || LIMITS.defaultTtlMs, HOUR), LIMITS.maxTtlMs);
  return db.runTransaction(async (tx) => {
    const {group, plus} = await loadGroup(tx, db, groupId, now);
    assertCanManage(group, plus, uid);
    const active = await tx.get(
      db.collection('groupInvites').where('groupId', '==', groupId).where('expiresAt', '>', now),
    );
    if (active.docs.filter((d) => !d.data().revokedAt).length >= LIMITS.maxActiveInvitesPerGroup) {
      throw fail('resource-exhausted', 'too-many-invites');
    }
    const token = newToken();
    const id = hashToken(token);
    const expiresAt = now + ttl;
    tx.set(db.doc(`groupInvites/${id}`), {groupId, createdBy: uid, createdAt: now, expiresAt, revokedAt: null});
    return {token, inviteId: id, expiresAt};
  });
}

async function revoke({db, uid, now, groupId, inviteId}) {
  if (!str(groupId) || !str(inviteId)) throw fail('invalid-argument', 'invalid');
  return db.runTransaction(async (tx) => {
    const {group, plus} = await loadGroup(tx, db, groupId, now);
    assertCanManage(group, plus, uid);
    const ref = db.doc(`groupInvites/${inviteId}`);
    const snap = await tx.get(ref);
    if (!snap.exists || snap.data().groupId !== groupId) throw fail('not-found', 'invite-invalid');
    if (!snap.data().revokedAt) tx.update(ref, {revokedAt: now, revokedBy: uid});
    return {ok: true};
  });
}

/** O que quem tem o link pode saber do grupo antes de pedir para entrar. */
async function preview({db, uid, now, token}) {
  return db.runTransaction(async (tx) => {
    const {invite} = await loadInvite(tx, db, token, now);
    const {group, capacity, plus} = await loadGroup(tx, db, invite.groupId, now);
    const inviter = await tx.get(db.doc(`users/${invite.createdBy}`));
    const mine = await tx.get(db.doc(`groupJoinRequests/${requestId(invite.groupId, uid)}`));
    return {
      groupName: str(group.name),
      photoUrl: typeof group.photoUrl === 'string' ? group.photoUrl : null,
      memberCount: group.memberIds.length,
      full: group.memberIds.length >= capacity,
      inviterName: inviter.exists ? str(inviter.data().firstName) : '',
      expiresAt: invite.expiresAt,
      alreadyMember: group.memberIds.includes(uid),
      autoJoin: Boolean(plus),
      pending: mine.exists && mine.data().status === 'pending',
    };
  });
}

async function request({db, uid, now, token}) {
  return db.runTransaction(async (tx) => {
    const {invite, id: inviteId} = await loadInvite(tx, db, token, now);
    const groupId = invite.groupId;
    const {group, capacity, plus, ref: groupRef} = await loadGroup(tx, db, groupId, now);
    if (group.memberIds.includes(uid)) throw fail('already-exists', 'already-member');
    if (group.memberIds.length >= capacity) throw fail('resource-exhausted', 'group-full');

    const ref = db.doc(`groupJoinRequests/${requestId(groupId, uid)}`);
    const existing = await tx.get(ref);
    if (existing.exists) {
      const prev = existing.data();
      if (prev.status === 'pending') return {status: 'pending'};
      if (prev.status === 'rejected' && now < prev.decidedAt + LIMITS.rejectedCooldownMs) {
        throw fail('permission-denied', 'request-rejected');
      }
    }
    const pending = plus ? null : await tx.get(
      db.collection('groupJoinRequests').where('groupId', '==', groupId).where('status', '==', 'pending'),
    );
    if (pending && pending.size >= LIMITS.maxPendingRequestsPerGroup) throw fail('resource-exhausted', 'too-many-requests');

    const profile = await tx.get(db.doc(`users/${uid}`));
    const data = profile.exists ? profile.data() : {};
    if (plus) {
      // Grupo Plus: o link já é a autorização do titular.
      const person = {
        uid, firstName: str(data.firstName), lastName: str(data.lastName),
        photoUrl: typeof data.photoUrl === 'string' ? data.photoUrl : null,
      };
      addMember(tx, db, groupRef, groupId, person, now);
      tx.set(ref, {
        groupId, uid, inviteId, status: 'approved', firstName: person.firstName, lastName: person.lastName,
        photoUrl: person.photoUrl, createdAt: now, decidedAt: now, decidedBy: invite.createdBy,
      });
      return {status: 'approved'};
    }
    tx.set(ref, {
      groupId,
      uid,
      inviteId,
      status: 'pending',
      firstName: str(data.firstName),
      lastName: str(data.lastName),
      photoUrl: typeof data.photoUrl === 'string' ? data.photoUrl : null,
      createdAt: now,
      decidedAt: null,
      decidedBy: null,
    });
    return {status: 'pending'};
  });
}

/** Em grupo comum qualquer membro aprova ou recusa; no Plus, só o titular. Aprovar revalida capacidade e cobrança. */
async function decide({db, uid, now, groupId, requesterUid, approve}) {
  if (!str(groupId) || !str(requesterUid)) throw fail('invalid-argument', 'invalid');
  return db.runTransaction(async (tx) => {
    const ref = db.doc(`groupJoinRequests/${requestId(groupId, requesterUid)}`);
    const reqSnap = await tx.get(ref);
    const {group, capacity, plus, ref: groupRef} = await loadGroup(tx, db, groupId, now);
    assertCanManage(group, plus, uid);
    if (!reqSnap.exists || reqSnap.data().status !== 'pending') throw fail('not-found', 'request-not-found');
    const req = reqSnap.data();

    if (!approve) {
      tx.update(ref, {status: 'rejected', decidedAt: now, decidedBy: uid});
      return {status: 'rejected'};
    }
    if (group.memberIds.includes(requesterUid)) {
      tx.update(ref, {status: 'approved', decidedAt: now, decidedBy: uid});
      return {status: 'approved'};
    }
    if (group.memberIds.length >= capacity) throw fail('resource-exhausted', 'group-full');
    addMember(tx, db, groupRef, groupId, {uid: requesterUid, firstName: req.firstName, lastName: req.lastName, photoUrl: req.photoUrl}, now);
    tx.update(ref, {status: 'approved', decidedAt: now, decidedBy: uid});
    return {status: 'approved'};
  });
}

/** Cancela o próprio pedido pendente. O grupo é resolvido pelo token (mesmo expirado). */
async function cancel({db, uid, token}) {
  if (!isToken(token)) throw fail('not-found', 'invite-invalid');
  const invite = await db.doc(`groupInvites/${hashToken(token)}`).get();
  if (!invite.exists) throw fail('not-found', 'invite-invalid');
  const groupId = invite.data().groupId;
  const ref = db.doc(`groupJoinRequests/${requestId(groupId, uid)}`);
  const snap = await ref.get();
  if (snap.exists && snap.data().status === 'pending') await ref.delete();
  return {ok: true};
}

/** Remove convites e solicitações de um grupo apagado. */
async function purgeGroup(db, groupId) {
  for (const col of ['groupInvites', 'groupJoinRequests']) {
    const snap = await db.collection(col).where('groupId', '==', groupId).get();
    for (let i = 0; i < snap.docs.length; i += 400) {
      const batch = db.batch();
      snap.docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref));
      await batch.commit();
    }
  }
}

const ACTIONS = {create, revoke, preview, request, decide, cancel};

const invites = onCall(async (req) => {
  if (!req.auth) throw new HttpsError('unauthenticated', 'unauthenticated');
  const {action, ...args} = req.data || {};
  const handler = Object.prototype.hasOwnProperty.call(ACTIONS, action) ? ACTIONS[action] : null;
  if (!handler) throw new HttpsError('invalid-argument', 'invalid');
  return handler({db: getFirestore(), uid: req.auth.uid, now: Date.now(), ...args});
});

const onGroupDeleted = onDocumentDeleted('groups/{groupId}', (event) =>
  purgeGroup(getFirestore(), event.params.groupId),
);

module.exports = {
  LIMITS, newToken, hashToken, isToken, inviteState,
  create, revoke, preview, request, decide, cancel, purgeGroup,
  invites, onGroupDeleted,
};
