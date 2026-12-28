import { formatPersonDate, normalizePersonDate } from './relativeActions.js';

export const moreLabel = 'More';
export const lessLabel = 'Less';

export const baptismFields = [
  { field: 'godparents', label: 'Godparents' },
  { field: 'baptism_date', label: 'Baptism date' },
  { field: 'baptism_place', label: 'Baptism place' },
];

// Baptism stays out of the regular edit form until More is opened.
export const visibleBaptismFields = (expanded) => (expanded ? baptismFields : []);

export const emptyBaptismForm = {
  baptismDate: '',
  baptismPlace: '',
  godparents: [],
};

export const baptismFormFrom = (person = {}) => ({
  baptismDate: formatPersonDate(person.baptism_date || ''),
  baptismPlace: person.baptism_place || '',
  godparents: (person.godparents || []).map((godparent) => ({
    id: godparent.id || null,
    name: godparent.name || '',
    deleted: Boolean(godparent.deleted),
  })),
});

export const baptismPayload = (form) => ({
  baptism_date: normalizePersonDate(form.baptismDate) ?? String(form.baptismDate || '').trim(),
  baptism_place: String(form.baptismPlace || '').trim(),
  godparents: (form.godparents || []).map((godparent) => (
    godparent.id ? { person_id: godparent.id } : { name: String(godparent.name || '').trim() }
  )).filter((godparent) => godparent.person_id || godparent.name),
});

export const hasBaptismInfo = (person = {}) => Boolean(
  person.baptism_date || person.baptism_place || person.godparents?.length,
);

export const godparentFromPerson = (person) => ({
  id: person.id,
  name: [person.first_name, person.last_name].filter(Boolean).join(' ') || person.name || 'Unknown',
  deleted: Boolean(person.deleted),
});

export const godparentFromName = (name) => ({
  id: null,
  name: name.trim(),
  deleted: false,
});

export const addGodparent = (godparents, next) => {
  if (!next?.name) return godparents;
  const taken = godparents.some((godparent) => (
    (next.id && godparent.id === next.id) || (!next.id && !godparent.id && godparent.name === next.name)
  ));
  return taken ? godparents : [...godparents, next];
};
