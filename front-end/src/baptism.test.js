import assert from 'node:assert/strict';
import test from 'node:test';
import {
  addGodparent,
  baptismFormFrom,
  baptismPayload,
  godparentFromName,
  godparentFromPerson,
  hasBaptismInfo,
  visibleBaptismFields,
} from './baptism.js';

test('hides baptism fields until More is opened', () => {
  assert.deepEqual(visibleBaptismFields(false), []);
  assert.deepEqual(
    visibleBaptismFields(true).map(({ field, label }) => [field, label]),
    [['godparents', 'Godparents'], ['baptism_date', 'Baptism date'], ['baptism_place', 'Baptism place']],
  );
});

test('builds the baptism payload from the form, with people and free-text names', () => {
  assert.deepEqual(baptismPayload({
    baptismDate: '15.05.1987',
    baptismPlace: '  Солнечное ',
    godparents: [
      { id: 'godparent-1', name: 'Ivan Petrov' },
      { id: null, name: '  Aunt Olga  ' },
    ],
  }), {
    baptism_date: '1987-05-15',
    baptism_place: 'Солнечное',
    godparents: [{ person_id: 'godparent-1' }, { name: 'Aunt Olga' }],
  });
});

test('prefills baptism fields from a saved person', () => {
  assert.deepEqual(baptismFormFrom({
    baptism_date: '1987-05',
    baptism_place: 'Odesa',
    godparents: [{ id: 'abc', name: 'Maria', deleted: false }],
  }), {
    baptismDate: '05.1987',
    baptismPlace: 'Odesa',
    godparents: [{ id: 'abc', name: 'Maria', deleted: false }],
  });
});

test('knows when a person has any baptism details to show', () => {
  assert.equal(hasBaptismInfo({}), false);
  assert.equal(hasBaptismInfo({ baptism_place: 'Odesa' }), true);
  assert.equal(hasBaptismInfo({ godparents: [{ name: 'Maria' }] }), true);
});

test('adds a godparent once, from the tree or as a name', () => {
  const maria = godparentFromPerson({ id: 'm1', first_name: 'Maria', last_name: 'Ivanova' });
  const named = godparentFromName('  Aunt Olga ');
  const once = addGodparent([], maria);

  assert.deepEqual(once, [{ id: 'm1', name: 'Maria Ivanova', deleted: false }]);
  assert.deepEqual(addGodparent(once, maria), once);
  assert.deepEqual(addGodparent(once, named).map(({ name }) => name), ['Maria Ivanova', 'Aunt Olga']);
});
