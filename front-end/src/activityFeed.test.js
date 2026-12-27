import { test } from 'node:test';
import assert from 'node:assert/strict';
import { activityTitle, fieldLabel, formatValue, groupByDay } from './activityFeed.js';

test('names what happened to what', () => {
  assert.equal(activityTitle({ action: 'created', subject_type: 'Person' }), 'Added person');
  assert.equal(activityTitle({ action: 'updated', subject_type: 'PhotoComment' }), 'Changed photo comment');
});

test('labels known fields and readable unknown ones', () => {
  assert.equal(fieldLabel('father_id'), 'Father');
  assert.equal(fieldLabel('deceased'), 'Deceased');
  assert.equal(fieldLabel('new_thing'), 'New thing');
});

test('formats empty, list and boolean values', () => {
  assert.equal(formatValue(null), '—');
  assert.equal(formatValue([]), '—');
  assert.equal(formatValue(['a', 'b']), 'a, b');
  assert.equal(formatValue(true), 'Yes');
  assert.equal(formatValue(1987), '1987');
});

test('groups entries by day and keeps their order', () => {
  const days = groupByDay([
    { id: 3, created_at: '2026-12-21T12:00:00' },
    { id: 2, created_at: '2026-12-21T09:00:00' },
    { id: 1, created_at: '2026-12-20T09:00:00' },
  ], 'en-US');

  assert.deepEqual(days.map(({ day, activities }) => [day, activities.map(({ id }) => id)]), [
    ['December 21, 2026', [3, 2]],
    ['December 20, 2026', [1]],
  ]);
});
