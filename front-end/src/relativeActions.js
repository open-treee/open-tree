import { baptismFormFrom, baptismPayload } from './baptism.js';
import { importNetworkOf } from './profileLink.js';

const personRoles = ['man', 'woman'];
const relativeRelationships = ['father', 'mother', 'brother', 'sister', 'son', 'daughter'];
const ancestorRelationships = ['male_ancestor', 'female_ancestor'];
export const grandchildRelationships = ['granddaughter', 'grandson'];
const womanRelationships = ['mother', 'sister', 'daughter', 'granddaughter', 'female_ancestor'];
const inheritedLastNameRelationships = ['son', 'daughter', 'brother', 'sister', 'wife'];
const manRelationships = ['son', 'brother'];
const monthNames = new Map();

for (let month = 0; month < 12; month += 1) {
  for (const locale of ['en', 'ru', 'uk']) {
    for (const width of ['long', 'short']) {
      for (const day of [undefined, 'numeric']) {
        const name = new Intl.DateTimeFormat(locale, { month: width, day, timeZone: 'UTC' })
          .formatToParts(new Date(Date.UTC(2000, month, 1)))
          .find((part) => part.type === 'month').value;
        const normalized = name.toLowerCase().replace(/\.$/, '');
        monthNames.set(normalized, month + 1);
        monthNames.set(normalized.slice(0, 3), month + 1);
      }
    }
  }
}

export const isWomanRelationship = (relationship) => womanRelationships.includes(relationship);
export const isAncestorRelationship = (relationship) => ancestorRelationships.includes(relationship);

const feminineLastName = (lastName) => lastName
  .replace(/(ов|ев|ёв|ин|ын)$/, '$1а')
  .replace(/(ск|цк)ий$/, '$1ая');

export const inheritedLastName = (attributes, relationship) => {
  const man = attributes?.man;
  if (!man || man.deleted || !inheritedLastNameRelationships.includes(relationship)) {
    return '';
  }
  const lastName = man.last_name?.trim() || '';
  return manRelationships.includes(relationship) ? lastName : feminineLastName(lastName);
};

const personLabel = (person) => [person.first_name, person.last_name].filter(Boolean).join(' ') || 'Unknown';
const parentKey = (fatherId, motherId) => `${fatherId || ''}|${motherId || ''}`;

// Who can be the parents of a new or edited person, from the Person API (people with their couples):
// the given father and mother together, each of their couples, then each of them alone.
// Nothing is picked here; the form shows the list and its default.
export const parentChoices = ({ father = null, mother = null }) => {
  const choices = new Map();
  const add = (dad, mom) => {
    const key = parentKey(dad?.id, mom?.id);
    if (key === '|' || choices.has(key)) return;
    const label = dad && mom ? `${personLabel(dad)} & ${personLabel(mom)}` : `${personLabel(dad || mom)} only`;
    choices.set(key, { key, label, father: dad, mother: mom });
  };

  if (father && mother) add(father, mother);
  [father, mother].filter(Boolean).forEach((parent) => {
    (parent.couples || []).filter(({ partner }) => partner).forEach(({ partner }) => (
      parent === father ? add(father, partner) : add(partner, mother)
    ));
  });
  [father, mother].filter(Boolean).forEach((parent) => (parent === father ? add(father, null) : add(null, mother)));
  return [...choices.values()];
};

export const parentChoiceKey = (fatherId, motherId) => parentKey(fatherId, motherId);

// A new child or sibling with explicitly chosen parents, for POST /api/people.
export const buildPersonPayload = ({ relationship, person, parents }) => {
  const attributes = {
    first_name: person.firstName.trim(),
    last_name: person.lastName.trim(),
    birth_date: normalizePersonDate(person.birthDate) ?? person.birthDate.trim(),
    end_date: normalizePersonDate(person.endDate) ?? person.endDate.trim(),
    gender: isWomanRelationship(relationship) ? 'female' : 'male',
    father_id: parents?.father?.id || '',
    mother_id: parents?.mother?.id || '',
    ...(person.adopted && { adopted: true }),
    ...baptismPayload(person),
  };
  if (isWomanRelationship(relationship)) {
    attributes.maiden_name = person.maidenName.trim();
  }
  return { person: attributes };
};

// A new partner for POST /api/people/:id/couples: an existing person by id, or a new one.
export const buildPartnerPayload = ({ partnerRole, person, existingPartnerId }) => {
  if (existingPartnerId) return { partner_id: existingPartnerId };

  const partner = {
    first_name: person.firstName.trim(),
    last_name: person.lastName.trim(),
    birth_date: normalizePersonDate(person.birthDate) ?? person.birthDate.trim(),
    end_date: normalizePersonDate(person.endDate) ?? person.endDate.trim(),
    gender: partnerRole === 'woman' ? 'female' : 'male',
  };
  if (partnerRole === 'woman') {
    partner.maiden_name = person.maidenName.trim();
  }
  return { partner };
};

export const buildRelationCouplePayload = ({ relationshipType, parentRole, manName, womanName, womanMaidenName }) => {
  const manFirstName = manName.trim();
  const womanFirstName = womanName.trim();
  return {
    ...(manFirstName || (relationshipType === 'child' && parentRole === 'man')
      ? { man: { first_name: manFirstName } }
      : {}),
    ...(womanFirstName || (relationshipType === 'child' && parentRole === 'woman')
      ? { woman: { first_name: womanFirstName, maiden_name: womanMaidenName.trim() } }
      : {}),
  };
};

export const formatTreePersonName = (name, hasAvatar = false) => {
  const limit = hasAvatar ? 6 : 10;
  return name.length > limit ? `${name.slice(0, limit - 1)}…` : name;
};

export const linksFrom = (text) => text.split(/[\s,]+/).filter(Boolean);

export const personFormFrom = (person) => ({
  firstName: person.first_name || '',
  lastName: person.last_name || '',
  thirdName: person.third_name || '',
  maidenName: person.maiden_name || '',
  birthDate: formatPersonDate(person.birth_date || ''),
  endDate: formatPersonDate(person.end_date || ''),
  adopted: Boolean(person.adopted),
  deceased: Boolean(person.deceased),
  city: person.city || '',
  birthPlace: person.birth_place || '',
  phone: person.phone || '',
  instagramUrls: (person.instagram_urls || []).join('\n'),
  facebookUrls: (person.facebook_urls || []).join('\n'),
  odnoklassnikiUrls: (person.odnoklassniki_urls || []).join('\n'),
  telegramUrl: person.telegram_url || '',
  createdById: String(person.created_by_id ?? ''),
  editedById: String(person.edited_by_id ?? ''),
  ...baptismFormFrom(person),
});

export const buildContactPayload = (person) => ({
  phone: person.phone.trim(),
  instagram_urls: linksFrom(person.instagramUrls),
  facebook_urls: linksFrom(person.facebookUrls),
  odnoklassniki_urls: linksFrom(person.odnoklassnikiUrls),
  telegram_url: person.telegramUrl.trim(),
});

export const buildAuthorshipPayload = (person) => ({
  created_by_id: person.createdById,
  edited_by_id: person.editedById,
});

export const normalizePersonDate = (value) => {
  const raw = String(value || '').trim();
  if (!raw) return '';
  const parts = raw.toLowerCase().replace(/\.(?=\s|$)/g, '').split(/[\s./-]+/);
  if (parts.length > 3) return null;
  const yearFirst = /^\d{4}$/.test(parts[0]);
  const year = yearFirst ? parts[0] : parts.at(-1);
  if (!/^\d{4}$/.test(year) || Number(year) === 0) return null;
  if (parts.length === 1) return year;

  const monthPart = yearFirst ? parts[1] : parts.at(-2);
  const month = /^\d{1,2}$/.test(monthPart) ? Number(monthPart) : monthNames.get(monthPart);
  if (!month || month > 12) return null;
  const yearMonth = `${year}-${String(month).padStart(2, '0')}`;
  if (parts.length === 2) return yearMonth;

  const day = yearFirst ? parts[2] : parts[0];
  if (!/^\d{1,2}$/.test(day)) return null;
  const date = `${yearMonth}-${day.padStart(2, '0')}`;

  const parsed = new Date(`${date}T00:00:00Z`);
  return !Number.isNaN(parsed.getTime()) && parsed.toISOString().slice(0, 10) === date ? date : null;
};

export const formatPersonDate = (value) => {
  const normalized = normalizePersonDate(value);
  return normalized === null ? value : normalized.split('-').reverse().join('.');
};

export const dateInputValue = (value) => {
  const normalized = normalizePersonDate(value);
  return normalized?.length === 10 ? normalized : '';
};

export const buildRelativePayload = ({ personRole, relationship, person, existingAncestorId, existingGrandchildId }) => {
  if (existingGrandchildId) {
    return { person_role: personRole, relationship, existing_grandchild_id: existingGrandchildId };
  }
  if (existingAncestorId) {
    return { person_role: personRole, relationship, existing_ancestor_id: existingAncestorId };
  }

  const attributes = {
    first_name: person.firstName.trim(),
    last_name: person.lastName.trim(),
    birth_date: normalizePersonDate(person.birthDate) ?? person.birthDate.trim(),
    end_date: normalizePersonDate(person.endDate) ?? person.endDate.trim(),
    ...(person.adopted && { adopted: true }),
    ...baptismPayload(person),
  };
  if (isWomanRelationship(relationship)) {
    attributes.maiden_name = person.maidenName.trim();
  }

  return {
    person_role: personRole,
    relationship,
    person: attributes,
  };
};

// The people of a couple card, by role, for PATCH /api/couples/:id; with a role, that one person.
export const buildReplacementPayload = ({ role, person, pair }) => {
  if (role) {
    const attributes = {
      first_name: person.firstName.trim(),
      last_name: person.lastName.trim(),
      birth_date: normalizePersonDate(person.birthDate) ?? person.birthDate.trim(),
      end_date: normalizePersonDate(person.endDate) ?? person.endDate.trim(),
    };
    if (role === 'woman') {
      attributes.maiden_name = person.maidenName.trim();
    }
    return { [role]: attributes };
  }

  const attributes = {};
  const manFirstName = pair.manFirstName.trim();
  const manLastName = pair.manLastName.trim();
  const womanFirstName = pair.womanFirstName.trim();
  const womanLastName = pair.womanLastName.trim();

  if (manFirstName || manLastName) {
    attributes.man = { first_name: manFirstName, last_name: manLastName };
  }
  if (womanFirstName || womanLastName) {
    attributes.woman = { first_name: womanFirstName, last_name: womanLastName, maiden_name: pair.womanMaidenName.trim() };
  }

  return attributes;
};

export const isDeletedCouple = (attributes) => {
  const people = personRoles.map((role) => attributes?.[role]).filter(Boolean);
  return people.some((person) => person.deleted) && people.every((person) => person.deleted);
};

export const isEmptyCouple = (attributes) => (
  personRoles.every((role) => !attributes?.[role])
);

export const isDeceased = (person) => Boolean(person?.deceased || person?.end_date?.trim());

const yearOf = (date) => date?.match(/\b\d{4}\b/)?.[0] || '';

export const lifeYears = (person) => {
  const born = yearOf(person.birth_date);
  const died = yearOf(person.end_date);
  if (!isDeceased(person)) return born && `b. ${born}`;
  return born || died ? `${born || '?'} – ${died || '?'}` : 'Deceased';
};

export const findPersonNode = (node, personId) => {
  if (!node) {
    return null;
  }
  const role = personRoles.find((candidate) => node.attributes?.[candidate]?.person_id === personId);
  if (role) {
    return { node, role };
  }
  for (const child of node.children || []) {
    const match = findPersonNode(child, personId);
    if (match) {
      return match;
    }
  }
  return null;
};

// A person can always get another partner: the next one is a new couple, never a copy of the person.
export const personActions = [...relativeRelationships, ...ancestorRelationships, 'partner'];

export const buildNewPersonPayload = (person) => {
  const attributes = {
    first_name: person.firstName.trim(),
    last_name: person.lastName.trim(),
    third_name: person.thirdName.trim(),
    gender: person.gender,
    birth_date: normalizePersonDate(person.birthDate) ?? person.birthDate.trim(),
    end_date: normalizePersonDate(person.endDate) ?? person.endDate.trim(),
    city: person.city.trim(),
    birth_place: person.birthPlace.trim(),
    ...baptismPayload(person),
  };
  const profileUrl = person.profileUrl.trim();
  const network = importNetworkOf(profileUrl);
  if (network) attributes[network.linksField] = [profileUrl];
  if (person.nameTokens?.trim()) attributes.name_tokens = person.nameTokens.trim();
  if (person.shareNameTokens) attributes.share_name_tokens = true;
  if (person.gender === 'female') {
    attributes.maiden_name = person.maidenName.trim();
  }
  return { person: attributes };
};
