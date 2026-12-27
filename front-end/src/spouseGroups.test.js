import test from 'node:test';
import assert from 'node:assert/strict';
import { cascadeCards, groupSpouses, linkSourceX, slotX, spouseSlots } from './spouseGroups.js';

const person = (id, extra = {}) => ({ person_id: id, first_name: id, ...extra });
const couple = (id, man, woman, children) => ({
  id, attributes: { ...(man && { man }), ...(woman && { woman }) }, ...(children && { children }),
});
const cascadeLabel = (spouses) => {
  const { native, front, behind } = cascadeCards(spouses);
  return [`${native.person.first_name} & ${front.person.first_name}`, ...behind.map(({ person }) => person.first_name)]
    .join(' behind ');
};
const names = (node) => {
  const spouses = node.attributes?.spouses;
  const label = spouses
    ? (spouses.cascade ? cascadeLabel(spouses) : spouseSlots(spouses).map((slot) => slot.person.first_name).join(' | '))
    : ['man', 'woman'].map((role) => node.attributes?.[role]?.first_name).filter(Boolean).join(' & ');
  return node.children ? { [label]: node.children.map(names) } : label;
};

test('draws a root person with two wives once, children kept by mother', () => {
  const tree = {
    id: 'root-partners',
    attributes: { partners: true },
    children: [
      couple('c1', person('Ivan'), person('Maria'), [couple('c3', person('Nikolai'))]),
      couple('c2', person('Ivan'), person('Natalia'), [couple('c4', null, person('Veronika'))]),
    ],
  };
  const grouped = groupSpouses(tree);
  assert.deepEqual(names(grouped), { 'Maria | Ivan | Natalia': ['Nikolai', 'Veronika'] });
  assert.equal(grouped.id, 'c1');
  assert.deepEqual(grouped.children.map((child) => child.spouseIndex), [0, 1]);
});

test("deeper down shows the last couple with its children, earlier partners behind it", () => {
  const ivan = person('Ivan', { native: true });
  const tree = couple('p', person('Petr'), person('Vera'), [
    couple('c1', ivan, person('Maria'), [couple('k1', person('Nikolai'))]),
    couple('c2', ivan, person('Olga')),
    couple('c3', ivan, person('Natalia'), [couple('k3', null, person('Veronika'))]),
    couple('c5', person('Oleg', { native: true }), person('Nina')),
  ]);
  const grouped = groupSpouses(tree);
  assert.deepEqual(names(grouped), {
    'Petr & Vera': [{ 'Ivan & Natalia behind Olga behind Maria': ['Veronika'] }, 'Oleg & Nina'],
  });
  assert.equal(linkSourceX(grouped.children[0].attributes.spouses, 2), 0);
});

test('a couple without a partner adds no card; its children leave from the shared person', () => {
  const tree = couple('r', null, null, [
    couple('c1', person('Ivan', { native: true }), person('Maria'), [couple('k1', person('Nikolai'))]),
    couple('c2', person('Ivan', { native: true }), null, [couple('k2', person('Lev'))]),
  ]);
  tree.attributes.partners = true;
  const group = groupSpouses(tree);
  assert.deepEqual(names(group), { 'Maria | Ivan': ['Nikolai', 'Lev'] });
  const { spouses } = group.attributes;
  assert.equal(linkSourceX(spouses, 1), slotX(1, 2) + 45);
  assert.equal(linkSourceX(spouses, 0), 0);
});

test('a third wife has her line from her own card', () => {
  const ivan = person('Ivan');
  const group = groupSpouses({
    id: 'r',
    attributes: { partners: true },
    children: ['A', 'B', 'C'].map((wife, index) => couple(`c${index}`, ivan, person(wife))),
  });
  const { spouses } = group.attributes;
  assert.deepEqual(names(group), 'A | Ivan | B | C');
  assert.equal(linkSourceX(spouses, 0), (slotX(0, 4) + slotX(1, 4)) / 2 + 45);
  assert.equal(linkSourceX(spouses, 2), slotX(3, 4) + 45);
});

test('one couple per person stays as it was', () => {
  const tree = couple('p', person('Petr'), person('Vera'), [couple('c1', person('Ivan', { native: true }), person('Anna'))]);
  assert.deepEqual(groupSpouses(tree), tree);
});

test('a cascade keeps children with no other known parent', () => {
  const ivan = person('Ivan', { native: true });
  const tree = couple('p', person('Petr'), person('Vera'), [
    couple('c1', ivan, person('Maria'), [couple('k1', person('Nikolai'))]),
    couple('c2', ivan, person('Natalia'), [couple('k2', person('Boris'))]),
    couple('c3', ivan, null, [couple('k3', person('Lev'))]),
  ]);
  assert.deepEqual(names(groupSpouses(tree)), { 'Petr & Vera': [{ 'Ivan & Natalia behind Maria': ['Boris', 'Lev'] }] });
});

test('couples with no known partner merge into one card of the shared person', () => {
  const esfir = person('Esfir', { native: true });
  const tree = couple('p', person('Petr'), person('Vera'), [
    couple('c1', null, esfir, [couple('k1', person('Nikolai'))]),
    couple('c2', null, esfir, [couple('k2', person('Boris'))]),
  ]);
  const grouped = groupSpouses(tree);
  assert.deepEqual(names(grouped), { 'Petr & Vera': [{ Esfir: ['Nikolai', 'Boris'] }] });
  assert.equal(grouped.children[0].id, 'c1');
});
