// Words for the changes feed (GET /api/activities): what happened, to what, and which fields changed.

const subjectLabels = {
  Person: 'person',
  Couple: 'couple',
  Photo: 'photo',
  PhotoComment: 'photo comment',
  MediaItem: 'media',
  Document: 'document',
  DocumentGroup: 'group of documents',
  GodparentLink: 'godparent',
};

const actionLabels = {
  created: 'Added',
  updated: 'Changed',
  deleted: 'Deleted',
  restored: 'Restored',
};

const fieldLabels = {
  first_name: 'First name',
  last_name: 'Last name',
  third_name: 'Patronymic',
  maiden_name: 'Maiden name',
  birth_date: 'Birth date',
  birth_place: 'Birthplace',
  baptism_date: 'Baptism date',
  baptism_place: 'Baptism place',
  end_date: 'End date',
  father_id: 'Father',
  mother_id: 'Mother',
  man_id: 'Husband',
  woman_id: 'Wife',
  start_date: 'Together since',
  man_position: "Order among the husband's relationships",
  woman_position: "Order among the wife's relationships",
  telegram_url: 'Telegram',
  instagram_urls: 'Instagram',
  facebook_urls: 'Facebook',
  odnoklassniki_urls: 'Odnoklassniki',
  person_id: 'Person',
  couple_id: 'Family',
  album_id: 'Album',
  document_group_id: 'Group',
  author_id: 'Author',
};

export const feedActions = Object.keys(actionLabels);
export const feedSubjects = Object.keys(subjectLabels);

export const actionLabel = (action) => actionLabels[action] || action;
export const subjectLabel = (subjectType) => subjectLabels[subjectType] || subjectType;

// "Added person", "Changed couple".
export const activityTitle = ({ action, subject_type: subjectType }) => `${actionLabel(action)} ${subjectLabel(subjectType)}`;

const capitalized = (text) => text.charAt(0).toUpperCase() + text.slice(1);

export const fieldLabel = (field) => fieldLabels[field] || capitalized(field.replaceAll('_', ' '));

export const formatValue = (value) => {
  if (value === null || value === undefined || value === '' || (Array.isArray(value) && !value.length)) {
    return '—';
  }
  if (Array.isArray(value)) {
    return value.join(', ');
  }
  if (typeof value === 'boolean') {
    return value ? 'Yes' : 'No';
  }
  return String(value);
};

// Feed entries in the order they came, under one heading per local day.
export const groupByDay = (activities, locale = undefined) => activities.reduce((days, activity) => {
  const day = new Date(activity.created_at).toLocaleDateString(locale, { year: 'numeric', month: 'long', day: 'numeric' });
  const last = days[days.length - 1];
  if (last?.day === day) {
    last.activities.push(activity);
  } else {
    days.push({ day, activities: [activity] });
  }
  return days;
}, []);
