const isApplePlatform = /Mac|iP(hone|ad)/.test(globalThis.navigator?.platform);

export const shortcuts = {
  search: { mod: true, code: 'KeyP', name: 'P' },
  openPersonPage: { mod: true, type: 'dblclick', name: 'double-click' },
  previousPhoto: { code: 'ArrowLeft', repeats: true },
  nextPhoto: { code: 'ArrowRight', repeats: true },
};

export const hasModifiers = ({ mod = false, shift = false, alt = false }, event) => (
  (event.metaKey || event.ctrlKey) === mod && event.shiftKey === shift && event.altKey === alt
);

export const matchesShortcut = (shortcut, event) => (
  hasModifiers(shortcut, event) && (shortcut.code ? event.code === shortcut.code : event.type === shortcut.type)
);

export const shortcutLabel = ({ type, name }, isApple = isApplePlatform) => {
  const mod = isApple ? '⌘' : 'Ctrl';
  if (type) return `${mod} + ${name}`;
  return isApple ? `${mod}${name}` : `${mod}+${name}`;
};
