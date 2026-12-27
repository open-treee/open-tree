import test from 'node:test';
import assert from 'node:assert/strict';
import {
  applyTheme,
  normalizeThemePreference,
  readThemePreference,
  resolveTheme,
  writeThemePreference,
} from './theme.js';

const createStorage = () => {
  const values = new Map();

  return {
    getItem: (key) => values.get(key) ?? null,
    setItem: (key, value) => values.set(key, value),
    removeItem: (key) => values.delete(key),
  };
};

const createFailingStorage = () => ({
  getItem: () => {
    throw new Error('storage disabled');
  },
  setItem: () => {
    throw new Error('storage disabled');
  },
  removeItem: () => {},
});

test('falls back to the system preference for unknown values', () => {
  assert.equal(normalizeThemePreference('sepia'), 'system');
  assert.equal(normalizeThemePreference(null), 'system');
  assert.equal(normalizeThemePreference('dark'), 'dark');
});

test('follows the operating system when the preference is system', () => {
  assert.equal(resolveTheme('system', true), 'dark');
  assert.equal(resolveTheme('system', false), 'light');
});

test('keeps an explicit choice regardless of the operating system', () => {
  assert.equal(resolveTheme('light', true), 'light');
  assert.equal(resolveTheme('dark', false), 'dark');
});

test('persists and reads the chosen theme', () => {
  const storage = createStorage();

  writeThemePreference(storage, 'dark');

  assert.equal(readThemePreference(storage), 'dark');
});

test('ignores a stored value that is no longer supported', () => {
  const storage = createStorage();
  storage.setItem('heritage.theme', 'solarized');

  assert.equal(readThemePreference(storage), 'system');
});

test('keeps working when storage is unavailable', () => {
  const storage = createFailingStorage();

  writeThemePreference(storage, 'dark');

  assert.equal(readThemePreference(storage), 'system');
});

test('marks the document with the resolved theme', () => {
  const documentElement = { dataset: {}, style: {} };

  applyTheme(documentElement, 'dark');

  assert.equal(documentElement.dataset.theme, 'dark');
  assert.equal(documentElement.style.colorScheme, 'dark');
});
