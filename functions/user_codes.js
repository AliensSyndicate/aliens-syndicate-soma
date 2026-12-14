const crypto = require('node:crypto');
const {onDocumentWritten} = require('firebase-functions/v2/firestore');
const {getFirestore} = require('firebase-admin/firestore');

const CODE_CHARS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
const CODE_LENGTH = 8;
const CODE_PATTERN = /^[A-Z0-9]{8}$/;

const db = () => getFirestore();

function generateCode() {
  let code = '';
  for (let i = 0; i < CODE_LENGTH; i++) code += CODE_CHARS[crypto.randomInt(CODE_CHARS.length)];
  return code;
}

/** Normalises what a person typed or scanned: optional leading `#`, any case. */
function normalizeCode(value) {
  if (typeof value !== 'string') return null;
  const code = value.trim().replace(/^#/, '').toUpperCase();
  return CODE_PATTERN.test(code) ? code : null;
}

function searchName(data) {
  return `${data.firstName || ''} ${data.lastName || ''}`.trim().toLowerCase();
}

/**
 * Gives the person a unique 8-character code. `userCodes/{code}` is created
 * with `create()`, which fails if the code is taken, so two people can never
 * share one even when two requests race.
 */
async function reserveCode(uid) {
  for (let attempt = 0; attempt < 12; attempt++) {
    const code = generateCode();
    try {
      await db().doc(`userCodes/${code}`).create({uid});
      return code;
    } catch (error) {
      if (error.code !== 6 && error.code !== 'already-exists') throw error;
    }
  }
  throw new Error('Could not reserve a user code.');
}

/** Makes sure users/{uid} has its code and lower-case search name. */
async function ensureUserCode(uid) {
  const ref = db().doc(`users/${uid}`);
  const snapshot = await ref.get();
  if (!snapshot.exists) return null;
  const data = snapshot.data();
  const update = {};
  let code = CODE_PATTERN.test(data.userCode || '') ? data.userCode : null;
  if (!code) {
    code = await reserveCode(uid);
    update.userCode = code;
  }
  const name = searchName(data);
  if (data.searchName !== name) update.searchName = name;
  if (Object.keys(update).length) await ref.update(update);
  return code;
}

/**
 * Keeps the server-owned fields of a profile right and the name/picture copied
 * into each `connections/{pair}` document in step with the profile.
 */
exports.onUserWritten = onDocumentWritten('users/{uid}', async (event) => {
  const after = event.data.after;
  if (!after.exists) return;
  const uid = event.params.uid;
  await ensureUserCode(uid);
  const before = event.data.before.exists ? event.data.before.data() : null;
  const data = after.data();
  const changed = !before || ['firstName', 'lastName', 'photoUrl'].some((key) => (before[key] ?? null) !== (data[key] ?? null));
  if (!before || !changed) return;
  const pairs = await db().collection('connections').where('uids', 'array-contains', uid).get();
  await Promise.all(pairs.docs.map((doc) => doc.ref.update({
    [`profiles.${uid}`]: {firstName: data.firstName || '', lastName: data.lastName || '', photoUrl: data.photoUrl ?? null},
  })));
});

exports.ensureUserCode = ensureUserCode;
exports.normalizeCode = normalizeCode;
exports.generateCode = generateCode;
exports.searchName = searchName;
