import { formatPersonDate, isDeceased, linksFrom, normalizePersonDate } from './relativeActions.js';

export const genderNames = { male: 'Male', female: 'Female' };

const textKind = { toDraft: (value) => value || '', fromDraft: (draft) => draft.trim() };

export const factKinds = {
  text: textKind,
  tel: textKind,
  url: textKind,
  gender: textKind,
  date: {
    toDraft: (value) => formatPersonDate(value || ''),
    fromDraft: (draft) => normalizePersonDate(draft) ?? draft.trim(),
  },
  links: { toDraft: (value) => (value || []).join('\n'), fromDraft: linksFrom },
  flag: { toDraft: (value) => String(Boolean(value)), fromDraft: (draft) => draft === 'true' },
};

export const personFacts = (person) => [
  { field: 'first_name', label: 'First name', kind: 'text' },
  { field: 'last_name', label: 'Last name', kind: 'text' },
  { field: 'maiden_name', label: 'Maiden name', kind: 'text', hidden: person.gender === 'male' && !person.maiden_name },
  { field: 'third_name', label: 'Patronymic', kind: 'text' },
  { field: 'gender', label: 'Gender', kind: 'gender' },
  { field: 'birth_date', label: 'Born', kind: 'date' },
  { field: 'birth_place', label: 'Birthplace', kind: 'text' },
  { field: 'deceased', label: 'Deceased', kind: 'flag', hidden: Boolean(person.end_date) },
  { field: 'end_date', label: 'Died', kind: 'date', hidden: !isDeceased(person) },
  { field: 'city', label: 'Lives in', kind: 'text' },
  { field: 'phone', label: 'Phone', kind: 'tel' },
  { field: 'instagram_urls', label: 'Instagram', kind: 'links' },
  { field: 'facebook_urls', label: 'Facebook', kind: 'links' },
  { field: 'odnoklassniki_urls', label: 'Odnoklassniki', kind: 'links' },
  { field: 'telegram_url', label: 'Telegram', kind: 'url' },
  { field: 'adopted', label: 'Adopted', kind: 'flag' },
].filter(({ hidden }) => !hidden);
