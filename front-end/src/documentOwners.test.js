import test from 'node:test';
import assert from 'node:assert/strict';
import { familyOfNode, familyOwner, ownerPath, personOwner } from './documentOwners.js';

const arthur = personOwner({ id: 'arthur', name: 'Arthur Maple', avatar_url: null });
const maples = familyOwner({ id: 'maples', name: 'Arthur Maple & Rose Maple Family', people: [] });

test('an owner opens the page of the person or the tree of the family', () => {
  assert.equal(ownerPath(arthur), '/people/arthur');
  assert.equal(ownerPath(maples), '/?family=maples');
});

test('a family in the tree is named after the people who are still in it', () => {
  const man = { first_name: 'Arthur', last_name: 'Maple', avatar_url: '/arthur.jpg' };
  const woman = { first_name: 'Rose', last_name: 'Maple' };
  const nameOf = (attributes) => familyOfNode({ id: 'maples', attributes }).name;

  assert.equal(nameOf({ man, woman }), 'Arthur Maple & Rose Maple Family');
  assert.equal(nameOf({ man, woman: { deleted: true } }), 'Arthur Maple Family');
  assert.equal(nameOf({ man: {} }), 'Family');
  assert.deepEqual(familyOfNode({ id: 'maples', attributes: { man } }).people, [{ name: 'Arthur Maple', avatar_url: '/arthur.jpg' }]);
});
