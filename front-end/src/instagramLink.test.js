import test from 'node:test';
import assert from 'node:assert/strict';
import { isInstagramProfileUrl } from './instagramLink.js';

test('accepts an Instagram profile link, with or without www and query', () => {
  assert.equal(isInstagramProfileUrl('https://www.instagram.com/anna/'), true);
  assert.equal(isInstagramProfileUrl(' https://instagram.com/anna?igsh=abc '), true);
});

test('rejects other links and plain text', () => {
  assert.equal(isInstagramProfileUrl('https://www.instagram.com/'), false);
  assert.equal(isInstagramProfileUrl('http://www.instagram.com/anna'), false);
  assert.equal(isInstagramProfileUrl('https://example.com/anna'), false);
  assert.equal(isInstagramProfileUrl('anna'), false);
});
