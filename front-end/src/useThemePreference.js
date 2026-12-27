import { useCallback, useEffect, useState } from 'react';
import {
  applyTheme,
  normalizeThemePreference,
  readThemePreference,
  resolveTheme,
  writeThemePreference,
} from './theme';

const darkMediaQuery = () => window.matchMedia('(prefers-color-scheme: dark)');

export const useThemePreference = () => {
  const [preference, setPreference] = useState(
    () => readThemePreference(window.localStorage),
  );
  const [prefersDark, setPrefersDark] = useState(() => darkMediaQuery().matches);

  useEffect(() => {
    const query = darkMediaQuery();
    const handleChange = (event) => setPrefersDark(event.matches);

    query.addEventListener('change', handleChange);
    return () => query.removeEventListener('change', handleChange);
  }, []);

  const theme = resolveTheme(preference, prefersDark);

  useEffect(() => {
    applyTheme(document.documentElement, theme);
  }, [theme]);

  const choosePreference = useCallback((next) => {
    const normalized = normalizeThemePreference(next);
    writeThemePreference(window.localStorage, normalized);
    setPreference(normalized);
  }, []);

  return { preference, theme, choosePreference };
};
