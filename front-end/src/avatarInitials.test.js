import test from 'node:test';
import assert from 'node:assert/strict';
import { initialsOf, personName } from './avatarInitials.js';

test('takes the first letters of the first two words', () => {
  assert.equal(initialsOf('надежда арсенова иванова'), 'НА');
  assert.equal(initialsOf('Ivan'), 'I');
});

test('falls back to a question mark without a name', () => {
  assert.equal(initialsOf('  '), '?');
  assert.equal(initialsOf(undefined), '?');
});

test('joins the first and last name of a person', () => {
  assert.equal(personName({ first_name: ' Anna ', last_name: 'Ivanova' }), 'Anna Ivanova');
  assert.equal(personName({ first_name: 'Anna', last_name: null }), 'Anna');
  assert.equal(personName(null), '');
});
