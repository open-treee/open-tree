export const themeStorageKey = 'heritage.theme';

export const themePreferences = ['system', 'light', 'dark'];

export const defaultThemePreference = 'system';

export const normalizeThemePreference = (value) => (
  themePreferences.includes(value) ? value : defaultThemePreference
);

export const resolveTheme = (preference, prefersDark) => {
  if (normalizeThemePreference(preference) === 'system') {
    return prefersDark ? 'dark' : 'light';
  }

  return normalizeThemePreference(preference);
};

export const readThemePreference = (storage) => {
  try {
    return normalizeThemePreference(storage.getItem(themeStorageKey));
  } catch {
    return defaultThemePreference;
  }
};

export const writeThemePreference = (storage, preference) => {
  try {
    storage.setItem(themeStorageKey, normalizeThemePreference(preference));
  } catch {
    // Storage can be unavailable (private mode, blocked cookies); the theme
    // still applies for this page load.
  }
};

export const applyTheme = (documentElement, theme) => {
  documentElement.dataset.theme = theme;
  documentElement.style.colorScheme = theme;
};
