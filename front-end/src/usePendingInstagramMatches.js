import { useEffect, useState } from 'react';
import axios from './axiosConfig';

const NAME_STAGES = [
  { stage: 'full_name', progress: 'Checking the full name in the tree…', matchLabel: 'Full name match' },
  { stage: 'similar_name', progress: 'Checking similar names in the tree…', matchLabel: 'Similar name' },
];
const SURNAME_STAGE = {
  stage: 'surname', progress: 'Checking surnames and maiden names in the tree…', matchLabel: 'Surname or maiden name match',
};

export function usePendingInstagramMatches(candidate, path) {
  const [search, setSearch] = useState(null);

  useEffect(() => {
    if (!candidate) return undefined;

    const controller = new AbortController();
    const findMatches = async () => {
      const matches = new Map();
      let incomplete = false;
      const stages = candidate.first_name ? [...NAME_STAGES, SURNAME_STAGE] : [SURNAME_STAGE];

      for (const { stage, progress, matchLabel } of stages) {
        setSearch({ candidate, progress, results: [] });
        try {
          const { data } = await axios.get(`${path}/matches`, {
            params: { stage, exclude: [...matches.keys()] }, signal: controller.signal,
          });
          for (const person of data) {
            if (!matches.has(person.id)) matches.set(person.id, { ...person, matchLabel });
          }
        } catch {
          incomplete = true;
        }
        if (controller.signal.aborted) return;
      }

      setSearch({ candidate, results: [...matches.values()], incomplete });
    };

    findMatches();
    return () => controller.abort();
  }, [candidate, path]);

  return search?.candidate === candidate ? search : null;
}
