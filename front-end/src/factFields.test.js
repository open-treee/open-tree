import assert from 'node:assert/strict';
import test from 'node:test';
import { factKinds, personFacts } from './factFields.js';

const fieldsOf = (person) => personFacts(person).map(({ field }) => field);

test('turns what is typed for a fact into the value to save', () => {
  assert.equal(factKinds.text.fromDraft('  Анна '), 'Анна');
  assert.equal(factKinds.date.fromDraft('май 1987'), '1987-05');
  assert.equal(factKinds.date.fromDraft(''), '');
  assert.equal(factKinds.flag.fromDraft('true'), true);
  assert.deepEqual(factKinds.links.fromDraft('https://a.com/1\nhttps://a.com/2\n'), ['https://a.com/1', 'https://a.com/2']);
  assert.deepEqual(factKinds.links.fromDraft(''), []);
});

test('shows a saved value for editing, empty ones included', () => {
  assert.equal(factKinds.text.toDraft(null), '');
  assert.equal(factKinds.date.toDraft('1987-05-15'), '15.05.1987');
  assert.equal(factKinds.flag.toDraft(null), 'false');
  assert.equal(factKinds.links.toDraft(['https://a.com/1', 'https://a.com/2']), 'https://a.com/1\nhttps://a.com/2');
});

test('offers only the facts that make sense for the person', () => {
  const living = fieldsOf({ gender: 'male' });
  assert.ok(living.includes('deceased') && !living.includes('end_date') && !living.includes('maiden_name'));

  const deceased = fieldsOf({ gender: 'female', deceased: true });
  assert.ok(deceased.includes('deceased') && deceased.includes('end_date') && deceased.includes('maiden_name'));

  const dated = fieldsOf({ gender: 'female', end_date: '2015' });
  assert.ok(dated.includes('end_date') && !dated.includes('deceased'));
});
