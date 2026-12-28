import { useEffect, useState } from 'react';
import axios from './axiosConfig';

const searchDelayMs = 150;

export const searchPeople = async (query) => (
  (await axios.get('/api/people', { params: { q: query } })).data
);

export const searchFamilies = async (query) => (
  (await axios.get('/api/couples', { params: { q: query } })).data
);

export const searchDocuments = async (query) => (
  (await axios.get('/api/document_search', { params: { q: query } })).data
);

export const useRemoteSearch = (query, search) => {
  const [found, setFound] = useState({ query: '', results: [] });
  const trimmed = query.trim();

  useEffect(() => {
    if (!search || !trimmed) {
      return undefined;
    }

    let isCurrent = true;
    const timer = setTimeout(async () => {
      try {
        const results = await search(trimmed);
        if (isCurrent) {
          setFound({ query: trimmed, results });
        }
      } catch {
        if (isCurrent) {
          setFound({ query: trimmed, results: [], failed: true });
        }
      }
    }, searchDelayMs);

    return () => {
      isCurrent = false;
      clearTimeout(timer);
    };
  }, [search, trimmed]);

  return {
    results: found.results,
    isSearching: Boolean(search && trimmed) && found.query !== trimmed,
    hasError: found.query === trimmed && Boolean(found.failed),
  };
};
