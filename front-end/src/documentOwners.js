import { personName } from './avatarInitials.js';
import { familyTreePath, personPagePath } from './familyTreeSelection.js';

export const personKind = 'person';
export const familyKind = 'family';
export const noOwnerKind = 'none';

export const ownerFields = { [personKind]: 'person_id', [familyKind]: 'couple_id' };

const everyDocument = 'all';
const ownerPaths = { [personKind]: personPagePath, [familyKind]: familyTreePath };
const coupleRoles = ['man', 'woman'];

export const documentFilters = [
  { id: everyDocument, label: 'All', empty: 'No documents yet. Keep certificates, letters, scans or tables here.' },
  { id: personKind, label: 'People', empty: 'No documents of one person yet.' },
  { id: familyKind, label: 'Families', empty: 'No family documents yet.' },
  { id: noOwnerKind, label: 'Not linked', empty: 'Every document is linked to a person or a family.' },
];

export const ownerKind = (owner) => owner?.kind ?? noOwnerKind;

export const ownerPath = ({ kind, id }) => ownerPaths[kind](id);

export const filterDocuments = (documents, filterId) => (
  filterId === everyDocument ? documents : documents.filter(({ owner }) => ownerKind(owner) === filterId)
);

export const personOwner = ({ id, name, avatar_url: avatarUrl }) => (
  { kind: personKind, id, name, people: [{ name, avatar_url: avatarUrl }] }
);

export const familyOwner = (family) => ({ kind: familyKind, ...family });

export const familyOfNode = ({ id, attributes }) => {
  const people = coupleRoles
    .map((role) => attributes[role])
    .filter((person) => person && !person.deleted)
    .map((person) => ({ name: personName(person), avatar_url: person.avatar_url }));
  const names = people.map(({ name }) => name).filter(Boolean);
  return { id, name: [names.join(' & '), 'Family'].filter(Boolean).join(' '), people };
};
