import test from 'node:test';
import assert from 'node:assert/strict';
import { treeCanvasBackgroundPosition } from './treeCanvasStyle.js';

test('moves the canvas grid with the tree translation', () => {
  assert.equal(
    treeCanvasBackgroundPosition({ x: 184.5, y: -72 }),
    '184.5px -72px',
  );
});
