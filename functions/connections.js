const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {getFirestore, FieldValue, FieldPath} = require('firebase-admin/firestore');

const {ensureUserCode, normalizeCode} = require('./user_codes');

const db = () => getFirestore();

const PAGE_SIZE = 30;
const MIN_SEARCH_LENGTH = 3;
const TABS = ['following', 'followers'];
const ACTIONS = ['follow', 'unfollow', 'cancel', 'removeFollower', 'accept', 'reject'];

const safeId = (value) => typeof value === 'string' && value.length > 0 && value.length <= 128 && !value.includes('/');
/** Document id of a directed pair: `{from}_{to}`. */
const directed = (from, to) => `${from}_${to}`;
/** Document id of a connection: the two uids in order, so a pair has one. */
const pairId = (a, b) => (a < b ? `${a}_${b}` : `${b}_${a}`);

/**
 * What the viewer may know about another person: name, picture, code and how
 * the two relate. Nothing else of the profile (email, groups, location) leaves
 * the server.
 */
async function publicProfile(doc, viewer, requestId) {
  if (!doc.exists || doc.id === viewer) return null;
  const data = doc.data();
  const incomingId = safeId(requestId) ? requestId : directed(doc.id, viewer);
  const [following, follower, pending, incoming] = await db().getAll(
    db().doc(`follow_relations/${directed(viewer, doc.id)}`),
    db().doc(`follow_relations/${directed(doc.id, viewer)}`),
    db().doc(`follow_requests/${directed(viewer, doc.id)}`),
    db().doc(`follow_requests/${incomingId}`),
  );
  const incomingData = incoming.exists ? incoming.data() : null;
  const isIncoming = incomingData != null && incomingData.requesterId === doc.id &&
    incomingData.targetId === viewer && incomingData.status === 'pending';
  return {
    id: doc.id,
    firstName: typeof data.firstName === 'string' ? data.firstName : '',
    lastName: typeof data.lastName === 'string' ? data.lastName : '',
    photoUrl: typeof data.photoUrl === 'string' ? data.photoUrl : null,
    userCode: typeof data.userCode === 'string' ? data.userCode : null,
    following: following.exists,
    follower: follower.exists,
    pending: pending.exists && pending.data().status === 'pending',
    incomingRequest: isIncoming,
    requestId: isIncoming ? incoming.id : null,
  };
}

async function profiles(docs, viewer, requestIds = new Map()) {
  const users = await Promise.all(docs.map((doc) => publicProfile(doc, viewer, requestIds.get(doc.id))));
  return users.filter(Boolean);
}

const userDocs = (ids) => (ids.length ? db().getAll(...[...new Set(ids)].map((id) => db().doc(`users/${id}`))) : []);

async function search(viewer, text) {
  const clean = text.replace(/^#/, '').trim();
  if ([...clean].length < MIN_SEARCH_LENGTH) return {users: [], nextCursor: null};
  const code = clean.toUpperCase();
  const name = clean.toLowerCase();
  const users = db().collection('users');
  const results = await Promise.all([
    users.orderBy('userCode').startAt(code).endAt(`${code}`).limit(PAGE_SIZE).get(),
    users.orderBy('searchName').startAt(name).endAt(`${name}`).limit(PAGE_SIZE).get(),
  ]);
  const docs = [...new Map(results.flatMap((result) => result.docs).map((doc) => [doc.id, doc])).values()].slice(0, PAGE_SIZE);
  return {users: await profiles(docs, viewer), nextCursor: null};
}

/**
 * Pending requests first (`r:` cursors), then the approved relations (`f:`
 * cursors), 30 at a time. `following` lists who the viewer follows and the
 * requests they sent; `followers` lists who follows them and the requests
 * they received.
 */
async function list(viewer, tab, cursor) {
  const incoming = tab === 'followers';
  const phase = typeof cursor === 'string' && cursor.startsWith('f:') ? 'relations' : 'requests';
  const after = typeof cursor === 'string' ? cursor.slice(2) : null;
  const requestIds = new Map();
  let docs = [];
  let nextCursor = null;
  if (phase === 'requests') {
    let query = db().collection('follow_requests')
      .where(incoming ? 'targetId' : 'requesterId', '==', viewer)
      .where('status', '==', 'pending')
      .orderBy(FieldPath.documentId())
      .limit(PAGE_SIZE);
    if (safeId(after)) query = query.startAfter(after);
    const snapshot = await query.get();
    const ids = snapshot.docs.map((doc) => {
      const id = doc.data()[incoming ? 'requesterId' : 'targetId'];
      if (incoming) requestIds.set(id, doc.id);
      return id;
    }).filter(safeId);
    docs = await userDocs(ids);
    if (snapshot.size === PAGE_SIZE) nextCursor = `r:${snapshot.docs.at(-1).id}`;
  }
  if (!nextCursor) {
    let query = db().collection('follow_relations')
      .where(incoming ? 'followingId' : 'followerId', '==', viewer)
      .orderBy(FieldPath.documentId())
      .limit(PAGE_SIZE);
    if (phase === 'relations' && safeId(after)) query = query.startAfter(after);
    const snapshot = await query.get();
    const ids = snapshot.docs.map((doc) => doc.data()[incoming ? 'followerId' : 'followingId']).filter(safeId);
    docs = [...docs, ...await userDocs(ids)];
    if (snapshot.size === PAGE_SIZE) nextCursor = `f:${snapshot.docs.at(-1).id}`;
  }
  docs = [...new Map(docs.map((doc) => [doc.id, doc])).values()];
  return {users: await profiles(docs, viewer, requestIds), nextCursor};
}

const connectionProfile = (data) => ({
  firstName: typeof data.firstName === 'string' ? data.firstName : '',
  lastName: typeof data.lastName === 'string' ? data.lastName : '',
  photoUrl: typeof data.photoUrl === 'string' ? data.photoUrl : null,
});

/**
 * Applies one relationship change in a transaction. Every profile is private:
 * following always sends a request the other person accepts or declines. Two
 * people who follow each other become a connection, the document groups read;
 * either one stopping removes it.
 */
async function updateRelationship(viewer, action, targetId, requestId) {
  if (!safeId(targetId) || targetId === viewer || !ACTIONS.includes(action)) {
    throw new HttpsError('invalid-argument', 'Invalid relationship action.');
  }
  const firestore = db();
  await firestore.runTransaction(async (transaction) => {
    const viewerRef = firestore.doc(`users/${viewer}`);
    const targetRef = firestore.doc(`users/${targetId}`);
    const outgoingRelation = firestore.doc(`follow_relations/${directed(viewer, targetId)}`);
    const incomingRelation = firestore.doc(`follow_relations/${directed(targetId, viewer)}`);
    const outgoingRef = firestore.doc(`follow_requests/${directed(viewer, targetId)}`);
    const incomingRef = firestore.doc(`follow_requests/${safeId(requestId) ? requestId : directed(targetId, viewer)}`);
    const connectionRef = firestore.doc(`connections/${pairId(viewer, targetId)}`);
    const [me, target, followingNow, followerNow, outgoing, incoming] = await transaction.getAll(
      viewerRef, targetRef, outgoingRelation, incomingRelation, outgoingRef, incomingRef,
    );
    if (!me.exists || !target.exists) throw new HttpsError('permission-denied', 'Relationship unavailable.');
    const outgoingPending = outgoing.exists && outgoing.data().status === 'pending';
    const incomingPending = incoming.exists && incoming.data().requesterId === targetId &&
      incoming.data().targetId === viewer && incoming.data().status === 'pending';
    const now = FieldValue.serverTimestamp();

    if (action === 'accept' || action === 'reject') {
      if (!incomingPending) throw new HttpsError('failed-precondition', 'Request is no longer pending.');
      transaction.update(incomingRef, {status: action === 'accept' ? 'accepted' : 'rejected', updatedAt: now});
      if (action === 'accept') {
        transaction.set(incomingRelation, {followerId: targetId, followingId: viewer, createdAt: now});
        if (followingNow.exists) {
          const [a, b] = viewer < targetId ? [viewer, targetId] : [targetId, viewer];
          transaction.set(connectionRef, {
            uids: [a, b],
            profiles: {[viewer]: connectionProfile(me.data()), [targetId]: connectionProfile(target.data())},
            createdAt: now,
          });
        }
      }
    } else if (action === 'follow') {
      // Repeating a pending or approved follow is a no-op, so nothing resets.
      if (followingNow.exists || outgoingPending) return;
      transaction.set(outgoingRef, {id: outgoingRef.id, requesterId: viewer, targetId, status: 'pending', createdAt: now, updatedAt: now});
    } else if (action === 'cancel') {
      if (outgoingPending) transaction.update(outgoingRef, {status: 'cancelled', updatedAt: now});
    } else if (action === 'unfollow') {
      transaction.delete(outgoingRelation);
      if (outgoingPending) transaction.update(outgoingRef, {status: 'cancelled', updatedAt: now});
      transaction.delete(connectionRef);
    } else if (action === 'removeFollower') {
      transaction.delete(incomingRelation);
      if (incomingPending) transaction.update(incomingRef, {status: 'cancelled', updatedAt: now});
      transaction.delete(connectionRef);
    }
  });
}

exports.connections = onCall({timeoutSeconds: 60}, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Authentication required.');
  const viewer = request.auth.uid;
  const {action, targetId, tab, query, cursor, requestId, code} = request.data || {};
  const me = await db().doc(`users/${viewer}`).get();
  if (!me.exists) throw new HttpsError('permission-denied', 'Account unavailable.');

  if (action === 'ensureCode') return {userCode: await ensureUserCode(viewer)};

  if (action === 'lookup') {
    const normalized = normalizeCode(code);
    if (!normalized) return {user: null};
    const owner = await db().doc(`userCodes/${normalized}`).get();
    if (!owner.exists) return {user: null};
    const [profile] = await profiles([await db().doc(`users/${owner.data().uid}`).get()], viewer);
    return {user: profile ?? null};
  }

  if (action === 'list') {
    if (!TABS.includes(tab)) throw new HttpsError('invalid-argument', 'Invalid tab.');
    const text = typeof query === 'string' ? query.trim().slice(0, 80) : '';
    return text ? search(viewer, text) : list(viewer, tab, cursor);
  }

  await updateRelationship(viewer, action, targetId, requestId);
  return {success: true};
});

exports.updateRelationship = updateRelationship;
exports.pairId = pairId;
