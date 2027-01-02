import { personFacts } from './factFields.js';

export const mergeSides = ['a', 'b'];

const combinedKinds = new Set(['links', 'flag']);

const mergeFields = (person) => [
  { field: 'avatar', label: 'Profile photo', kind: 'avatar', read: ({ avatar_url: url }) => url },
  ...personFacts(person)
    .filter(({ kind }) => !combinedKinds.has(kind))
    .map((fact) => ({ ...fact, read: (each) => each[fact.field] })),
  { field: 'baptism_date', label: 'Baptism date', kind: 'date', read: (each) => each.baptism_date },
  { field: 'baptism_place', label: 'Baptism place', kind: 'text', read: (each) => each.baptism_place },
  { field: 'father_id', label: 'Father', kind: 'relative', read: ({ relatives }) => relatives.father },
  { field: 'mother_id', label: 'Mother', kind: 'relative', read: ({ relatives }) => relatives.mother },
];

const identity = (value) => value.id ?? value;

export const mergeConflicts = (person, duplicate) => mergeFields(person)
  .map(({ field, label, kind, read }) => ({ field, label, kind, values: [read(person), read(duplicate)] }))
  .filter(({ values }) => values.every(Boolean) && identity(values[0]) !== identity(values[1]));
