import test from 'node:test';
import assert from 'node:assert/strict';
import { dispatchShortcut } from './shortcutDispatch.js';
import { matchesShortcut, shortcutLabel, shortcuts } from './shortcuts.js';

const noModifiers = { metaKey: false, ctrlKey: false, shiftKey: false, altKey: false };
const page = { closest: () => null };
const field = { closest: () => 'input' };

const press = (code, extra = {}) => ({
  type: 'keydown',
  code,
  target: page,
  repeat: false,
  isDefaultPrevented: false,
  preventDefault() { this.isDefaultPrevented = true; },
  ...noModifiers,
  ...extra,
});

const bind = (shortcut, calls, name, isCovered = false) => ({
  shortcut,
  scope: () => ({ querySelector: () => (isCovered ? 'dialog' : null) }),
  run: () => calls.push(name),
});

test('matches a key with Command or Ctrl and with nothing else', () => {
  assert.ok(matchesShortcut(shortcuts.search, press('KeyP', { metaKey: true })));
  assert.ok(matchesShortcut(shortcuts.search, press('KeyP', { ctrlKey: true })));
  assert.ok(!matchesShortcut(shortcuts.search, press('KeyP')));
  assert.ok(!matchesShortcut(shortcuts.search, press('KeyP', { metaKey: true, shiftKey: true })));
  assert.ok(!matchesShortcut(shortcuts.search, press('KeyO', { metaKey: true })));
});

test('leaves browser shortcuts with the same arrow key alone', () => {
  assert.ok(matchesShortcut(shortcuts.previousPhoto, press('ArrowLeft')));
  assert.ok(!matchesShortcut(shortcuts.previousPhoto, press('ArrowLeft', { metaKey: true })));
});

test('matches a double click with Command', () => {
  assert.ok(matchesShortcut(shortcuts.openPersonPage, { ...noModifiers, type: 'dblclick', metaKey: true }));
  assert.ok(!matchesShortcut(shortcuts.openPersonPage, { ...noModifiers, type: 'dblclick' }));
  assert.ok(!matchesShortcut(shortcuts.openPersonPage, { ...noModifiers, type: 'click', metaKey: true }));
});

test('names a shortcut the way the platform does', () => {
  assert.equal(shortcutLabel(shortcuts.search, true), '⌘P');
  assert.equal(shortcutLabel(shortcuts.search, false), 'Ctrl+P');
  assert.equal(shortcutLabel(shortcuts.openPersonPage, true), '⌘ + double-click');
});

test('runs only the shortcut whose window is in front', () => {
  const calls = [];
  const event = press('KeyP', { metaKey: true });

  dispatchShortcut([bind(shortcuts.search, calls, 'page', true), bind(shortcuts.search, calls, 'window')], event);

  assert.deepEqual(calls, ['window']);
});

test('keeps the browser from printing even when a window covers the page', () => {
  const calls = [];
  const event = press('KeyP', { metaKey: true });

  dispatchShortcut([bind(shortcuts.search, calls, 'page', true)], event);

  assert.deepEqual(calls, []);
  assert.ok(event.isDefaultPrevented);
});

test('leaves plain keys to a field but not the ones with Command', () => {
  const calls = [];
  const arrow = press('ArrowLeft', { target: field });

  dispatchShortcut([bind(shortcuts.previousPhoto, calls, 'photo')], arrow);
  dispatchShortcut([bind(shortcuts.search, calls, 'search')], press('KeyP', { metaKey: true, target: field }));

  assert.deepEqual(calls, ['search']);
  assert.ok(!arrow.isDefaultPrevented);
});

test('repeats while a key is held only where it makes sense', () => {
  const calls = [];
  const bindings = [bind(shortcuts.search, calls, 'search'), bind(shortcuts.nextPhoto, calls, 'photo')];

  dispatchShortcut(bindings, press('KeyP', { metaKey: true, repeat: true }));
  dispatchShortcut(bindings, press('ArrowRight', { repeat: true }));

  assert.deepEqual(calls, ['photo']);
});
