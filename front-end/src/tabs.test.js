import test from 'node:test';
import assert from 'node:assert/strict';
import { neighbourTab } from './tabs.js';

const tabs = [{ id: 'photo' }, { id: 'video' }, { id: 'audio' }];

test('arrow keys move to the next tab and go round at the ends', () => {
  assert.equal(neighbourTab(tabs, 'photo', 'ArrowRight'), 'video');
  assert.equal(neighbourTab(tabs, 'audio', 'ArrowRight'), 'photo');
  assert.equal(neighbourTab(tabs, 'photo', 'ArrowLeft'), 'audio');
  assert.equal(neighbourTab(tabs, 'photo', 'Enter'), null);
});
