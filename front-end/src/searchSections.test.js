import { test } from 'node:test';
import assert from 'node:assert/strict';
import { limitNote, overviewId, resultCount, searchSections } from './searchSections.js';

const found = (id, count, limit) => ({ id, limit, items: Array.from({ length: count }, (_, index) => `${id} ${index}`) });
const kinds = [found('families', 7, 50), found('people', 0, 10), found('documents', 2, 50)];
const shape = (sections) => sections.map(({ id, items, firstIndex }) => [id, items.length, firstIndex]);

test('the overview shows the start of each kind when several have results, numbered as one list', () => {
  assert.deepEqual(shape(searchSections(kinds, overviewId)), [['families', 3, 0], ['documents', 2, 3]]);
  assert.deepEqual(shape(searchSections(kinds, 'families')), [['families', 7, 0]]);
  assert.deepEqual(shape(searchSections([kinds[0], kinds[1]], overviewId)), [['families', 7, 0]]);
  assert.deepEqual(searchSections(kinds, 'people'), []);
});

test('says when there is more than the list shows', () => {
  const full = found('people', 10, 10);

  assert.equal(resultCount(kinds), 9);
  assert.equal(resultCount([...kinds, full]), '19+');
  assert.match(limitNote(kinds, overviewId), /^First 3 of each/);
  assert.equal(limitNote(kinds, 'families'), '');
  assert.match(limitNote([full], 'people'), /^First 10 shown/);
});
