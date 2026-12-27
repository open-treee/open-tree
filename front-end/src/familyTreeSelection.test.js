import test from 'node:test';
import assert from 'node:assert/strict';
import {
  documentGroupFrom,
  documentGroupPath,
  documentPageFrom,
  documentPagePath,
  familyLinkFrom,
  familyTreePath,
  filterFamilyTrees,
  personLinkFrom,
  personPageFrom,
  personPagePath,
  personTreePath,
  readSelectedFamilyId,
  writeSelectedFamilyId,
} from './familyTreeSelection.js';

const createStorage = () => {
  const values = new Map();

  return {
    getItem: (key) => values.get(key) ?? null,
    setItem: (key, value) => values.set(key, value),
    removeItem: (key) => values.delete(key),
  };
};

test('finds a family tree when query characters appear in order', () => {
  const families = [
    { id: 'parent', name: 'Konstantin Petrov & Anastasia Orlova Family' },
    { id: 'child', name: 'Sasha & Yulia Family' },
  ];

  assert.deepEqual(filterFamilyTrees(families, 'syf'), [families[1]]);
});

test('finds a family by names typed in any order', () => {
  const families = [
    { id: 'other', name: 'Иван Петров & Мария Петрова Family' },
    { id: 'pavel', name: 'Павел Иванов & Полина Иванова Family' },
  ];

  ['Павел Иванов Полина Иванова family', 'Павел Полина', 'Полина Иванова', 'Полина Павел', 'полина  павел']
    .forEach((query) => assert.deepEqual(filterFamilyTrees(families, query).map(({ id }) => id), ['pavel'], query));
});

test('lists names that start with the typed words first and hides loose matches when exact ones exist', () => {
  const families = [
    { id: 'loose', name: 'Иван Григорьев & Светлана Григорьева Family' },
    { id: 'inside', name: 'Мария Карсенеску Family' },
    { id: 'start', name: 'Надежда Арсенова Family' },
  ];

  assert.deepEqual(filterFamilyTrees(families, 'Арсен').map(({ id }) => id), ['start', 'inside']);
});

test('falls back to loose matches when no name contains the typed words', () => {
  const families = [{ id: 'loose', name: 'Иван Григорьев & Светлана Григорьева Family' }];

  assert.deepEqual(filterFamilyTrees(families, 'Арсен'), families);
});

test('treats ё and е as the same letter', () => {
  const families = [{ id: 'semen', name: 'Семён Ёлкин Family' }];

  assert.deepEqual(filterFamilyTrees(families, 'семен елкин'), families);
});

test('finds nothing when one of the words is missing', () => {
  const families = [{ id: 'pavel', name: 'Павел Иванов & Полина Иванова Family' }];

  assert.deepEqual(filterFamilyTrees(families, 'Полина Зубкова'), []);
});

test('persists and reads the selected family id', () => {
  const storage = createStorage();

  writeSelectedFamilyId(storage, 'child');

  assert.equal(readSelectedFamilyId(storage), 'child');
});

test('clears an obsolete selected family id', () => {
  const storage = createStorage();
  writeSelectedFamilyId(storage, 'obsolete');

  writeSelectedFamilyId(storage, '');

  assert.equal(readSelectedFamilyId(storage), '');
});

test('reads which person a link opens and whether to edit them', () => {
  assert.deepEqual(personLinkFrom('?person=abc-1&edit=1'), { personId: 'abc-1', edit: true });
  assert.deepEqual(personLinkFrom('?person=abc-1'), { personId: 'abc-1', edit: false });
  assert.equal(personLinkFrom(''), null);
});

test('links to a family tree and reads the link back', () => {
  assert.equal(familyLinkFrom(new URL(familyTreePath('abc-1'), 'http://localhost').search), 'abc-1');
  assert.equal(familyLinkFrom('?person=abc-1'), '');
});

test('links to a person page and to the person in the tree, and reads both back', () => {
  assert.equal(personPageFrom(personPagePath('abc-1')), 'abc-1');
  assert.equal(personPageFrom('/'), null);
  assert.equal(personPageFrom('/people/abc-1/photos'), null);
  assert.equal(personLinkFrom(new URL(personTreePath('abc-1'), 'http://localhost').search).personId, 'abc-1');
});

test('links to the page of a document and to a group on the documents page, and reads both back', () => {
  const documentId = '24f0582c-da06-44d6-88f1-96c94ba9fba2';

  assert.equal(documentPageFrom(documentPagePath(documentId)), documentId);
  assert.equal(documentPageFrom('/documents'), null);
  assert.equal(documentGroupFrom(new URL(documentGroupPath(3), 'http://localhost').search), 3);
  assert.equal(documentGroupFrom(''), null);
});
