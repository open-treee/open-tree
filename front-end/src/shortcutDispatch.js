import { fieldSelector, openModalSelector } from './domSelectors.js';
import { matchesShortcut } from './shortcuts.js';

const canRun = ({ shortcut, scope }, event) => (
  (shortcut.repeats || !event.repeat)
  && (shortcut.mod || !event.target.closest(fieldSelector))
  && !scope().querySelector(openModalSelector)
);

export const dispatchShortcut = (bindings, event) => {
  const matching = [...bindings].filter(({ shortcut }) => matchesShortcut(shortcut, event));
  if (matching.some(({ shortcut }) => shortcut.mod)) event.preventDefault();
  matching.find((binding) => canRun(binding, event))?.run();
};
