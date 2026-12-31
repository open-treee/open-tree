import { personPagePath } from './familyTreeSelection';
import { hasModifiers, matchesShortcut, shortcutLabel, shortcuts } from './shortcuts';

export const personPageHint = `${shortcutLabel(shortcuts.openPersonPage)} to open the page`;

const personIdAt = (element) => element.closest('a, [data-person-id]')?.dataset.personId;

const openInFrontTab = (path) => setTimeout(() => window.open(path, '_blank', 'noopener'));

export const personPageShortcut = {
  onClickCapture: (event) => {
    if (hasModifiers(shortcuts.openPersonPage, event) && personIdAt(event.target)) event.stopPropagation();
  },
  onDoubleClickCapture: (event) => {
    const personId = personIdAt(event.target);
    if (!personId || !matchesShortcut(shortcuts.openPersonPage, event)) return;
    event.stopPropagation();
    openInFrontTab(personPagePath(personId));
  },
};
