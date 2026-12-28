import test from 'node:test';
import assert from 'node:assert/strict';
import { documentFilters } from './documentOwners.js';
import { countDocuments, documentsByFolder, filterLibrary } from './documentLibrary.js';

const arthur = { kind: 'person' };
const maples = { kind: 'family' };

test('each filter shows and counts the documents of its kind of owner, with those in groups', () => {
  const library = {
    documents: [{ owner: arthur }, { owner: maples }, { owner: null }],
    groups: [{ owner: maples, documents: [{}, {}] }, { owner: null, documents: [] }],
  };

  assert.deepEqual(documentFilters.map(({ id }) => countDocuments(filterLibrary(library, id))), [5, 1, 3, 1]);
  assert.equal(filterLibrary(library, 'none').groups.length, 1);
});

test('the documents of a group are kept by folder, in the order they came', () => {
  const documents = [{ id: 1, folder: 'Archive' }, { id: 2, folder: 'Archive/1975' }, { id: 3, folder: 'Archive' }, { id: 4, folder: null }];

  assert.deepEqual(documentsByFolder(documents).map(({ folder, items }) => [folder, items.map(({ id }) => id)]),
    [['Archive', [1, 3]], ['Archive/1975', [2]], ['', [4]]]);
});
