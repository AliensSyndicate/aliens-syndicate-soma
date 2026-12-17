const test = require('node:test');
const assert = require('node:assert/strict');
const {DAY, applyBillingEvent, computeWindow, statusAt, tierFor, nextTierAbove, TIERS} = require('./billing');

const T0 = Date.UTC(2026, 0, 31, 12); // vencimento num fim de mês: sem ambiguidade de calendário

test('failed renewal: 7 days active, 7 days inactive, then deleted (by timestamps)', () => {
  const sub = {paidThrough: T0};
  assert.equal(statusAt(sub, T0 - 1), 'active');
  assert.equal(statusAt(sub, T0 + 7 * DAY - 1), 'active');
  assert.equal(statusAt(sub, T0 + 7 * DAY), 'inactive');
  assert.equal(statusAt(sub, T0 + 14 * DAY - 1), 'inactive');
  assert.equal(statusAt(sub, T0 + 14 * DAY), 'deleted');
  assert.deepEqual(computeWindow(sub), {activeUntil: T0 + 7 * DAY, deleteAfter: T0 + 14 * DAY});
});

test('voluntary cancellation keeps benefits to the end of the paid period only', () => {
  const sub = {paidThrough: T0, cancelledVoluntarily: true};
  assert.equal(statusAt(sub, T0 - 1), 'active');
  assert.equal(statusAt(sub, T0), 'inactive');
});

test('renewal while inactive restores the group automatically', () => {
  let sub = applyBillingEvent(null, {id: 'e1', at: T0 - DAY, type: 'INITIAL_PURCHASE', expiresAt: T0, maxMembers: 5, ownerUid: 'ana'}).sub;
  assert.equal(sub.status, 'active');
  const during = T0 + 9 * DAY; // fase inativa
  assert.equal(statusAt(sub, during), 'inactive');
  const r = applyBillingEvent(sub, {id: 'e2', at: during, type: 'RENEWAL', expiresAt: T0 + 30 * DAY});
  assert.equal(r.changed, true);
  assert.equal(r.sub.status, 'active');
  assert.equal(r.sub.maxMembers, 5, 'capacity kept');
});

test('events are idempotent and old ones are ignored', () => {
  const first = applyBillingEvent(null, {id: 'e1', at: 100, type: 'INITIAL_PURCHASE', expiresAt: T0, maxMembers: 10}).sub;
  assert.equal(applyBillingEvent(first, {id: 'e1', at: 100, type: 'RENEWAL', expiresAt: T0 + 1}).reason, 'duplicate');
  assert.equal(applyBillingEvent(first, {id: 'e0', at: 50, type: 'CANCELLATION'}).reason, 'stale');
});

test('billing issue is involuntary and cancellation is voluntary', () => {
  const base = applyBillingEvent(null, {id: 'a', at: 1, type: 'INITIAL_PURCHASE', expiresAt: T0, maxMembers: 5}).sub;
  assert.equal(applyBillingEvent(base, {id: 'b', at: 2, type: 'BILLING_ISSUE'}).sub.cancelledVoluntarily, false);
  assert.equal(applyBillingEvent(base, {id: 'c', at: 2, type: 'CANCELLATION'}).sub.cancelledVoluntarily, true);
});

test('a group already being purged is never restored by a late renewal', () => {
  const sub = {paidThrough: T0, purging: true, lastEventAt: 1};
  const r = applyBillingEvent(sub, {id: 'late', at: T0 + 15 * DAY, type: 'RENEWAL', expiresAt: T0 + 40 * DAY});
  assert.equal(r.changed, false);
  assert.equal(r.reason, 'purging');
});

test('tiers: capacity lookup and upgrade suggestion stop at the 100 ceiling', () => {
  assert.equal(tierFor(5).maxMembers, 5);
  assert.equal(tierFor(6).maxMembers, 10);
  assert.equal(tierFor(101), null);
  assert.equal(nextTierAbove(5).maxMembers, 10);
  assert.equal(nextTierAbove(100), null);
  assert.equal(TIERS.at(-1).maxMembers, 100);
});
