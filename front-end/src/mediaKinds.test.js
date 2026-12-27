import test from 'node:test';
import assert from 'node:assert/strict';
import { withSavedItem } from './mediaKinds.js';

const items = [{ id: 2, name: 'Song' }, { id: 1, name: 'Wedding' }];

test('a new item goes first and a changed one stays where it was', () => {
  assert.deepEqual(withSavedItem(items, { id: 3, name: 'Letter' }).map(({ id }) => id), [3, 2, 1]);
  assert.deepEqual(withSavedItem(items, { id: 1, name: 'Golden wedding' }), [items[0], { id: 1, name: 'Golden wedding' }]);
});
