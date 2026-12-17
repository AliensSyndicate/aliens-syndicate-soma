const test = require('node:test');
const assert = require('node:assert/strict');
const {convert} = require('./migrations/places_to_owners');

test('an old group place becomes the creator\'s place, shared with that group', () => {
  const {owner, master, share} = convert({id: 'p', name: 'Casa', createdBy: 'ana', groupId: 'g1'}, 'g1', 'zed');
  assert.equal(owner, 'ana');
  assert.deepEqual(master.sharedGroupIds, ['g1']);
  assert.equal(master.groupId, '');
  assert.equal(share.groupId, 'g1');
  assert.deepEqual(share.sharedGroupIds, []);
});

test('a place without creator goes to the group owner', () => {
  const {owner, share} = convert({id: 'p', name: 'Casa', groupId: 'g1'}, 'g1', 'zed');
  assert.equal(owner, 'zed');
  assert.equal(share.createdBy, 'zed');
});
