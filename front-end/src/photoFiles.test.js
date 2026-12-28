import { test } from 'node:test';
import assert from 'node:assert/strict';
import { isPhoto } from './photoFiles.js';

test('tells photos from other files', () => {
  const types = ['image/webp', 'image/heic', ''];

  assert.deepEqual(types.map((type) => isPhoto({ file: { type } })), [true, false, false]);
});
