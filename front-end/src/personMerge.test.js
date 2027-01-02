import assert from 'node:assert/strict';
import test from 'node:test';
import { mergeConflicts } from './personMerge.js';

const father = { id: 'arthur', name: 'Arthur Maple' };
const record = (attributes) => ({ gender: 'male', instagram_urls: [], relatives: { father: null, mother: null }, ...attributes });
const fieldsOf = (person, duplicate) => mergeConflicts(person, duplicate).map(({ field }) => field);

test('asks only about facts that both records have and that differ', () => {
  const person = record({ first_name: 'Peter', last_name: 'Maple', city: 'Oakville', end_date: '2004' });
  const duplicate = record({ first_name: 'Petr', last_name: 'Maple', birth_date: '1958', end_date: '2005' });

  assert.deepEqual(fieldsOf(person, duplicate), ['first_name', 'end_date']);
  assert.deepEqual(mergeConflicts(person, duplicate)[0].values, ['Peter', 'Petr']);
});

test('compares parents by who they are, not by name', () => {
  const person = record({ relatives: { father, mother: null } });

  assert.deepEqual(fieldsOf(person, record({ relatives: { father: { ...father }, mother: null } })), []);
  assert.deepEqual(fieldsOf(person, record({ relatives: { father: { ...father, id: 'other' }, mother: null } })), ['father_id']);
});

test('combines links and yes or no facts without asking', () => {
  const person = record({ instagram_urls: ['https://example.com/a'], adopted: true });
  const duplicate = record({ instagram_urls: ['https://example.com/b'], adopted: false });

  assert.deepEqual(fieldsOf(person, duplicate), []);
});

test('asks which profile photo to keep', () => {
  assert.deepEqual(fieldsOf(record({ avatar_url: '/a.png' }), record({ avatar_url: '/b.png' })), ['avatar']);
});

test('asks which baptism date and place to keep when both records have them', () => {
  const person = record({ baptism_date: '1980', baptism_place: 'Odesa' });
  const duplicate = record({ baptism_date: '1981', baptism_place: 'Kyiv' });

  assert.deepEqual(fieldsOf(person, duplicate), ['baptism_date', 'baptism_place']);
});
