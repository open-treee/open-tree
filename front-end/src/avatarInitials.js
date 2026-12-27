const maxInitials = 2;

export const initialsOf = (name) => {
  const initials = (name || '')
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, maxInitials)
    .map((word) => word[0].toLocaleUpperCase())
    .join('');
  return initials || '?';
};

export const personName = (person) => (
  [person?.first_name, person?.last_name].map((part) => part?.trim()).filter(Boolean).join(' ')
);
