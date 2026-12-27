export const selectedFamilyStorageKey = 'heritage.selectedFamilyId';

const documentPagePattern = /^\/documents\/([\w-]+)\/?$/;
const personPagePattern = /^\/people\/([\w-]+)\/?$/;

const wordStartScore = 3;
const containsScore = 2;
const fuzzyScore = 1;

const normalize = (value) => value.trim().toLocaleLowerCase().replaceAll('ё', 'е');

const wordsOf = (value) => value.split(/[^\p{L}\p{N}]+/u).filter(Boolean);

const fuzzyMatch = (value, query) => {
  let queryIndex = 0;

  for (const character of value) {
    if (character === query[queryIndex]) {
      queryIndex += 1;
    }
    if (queryIndex === query.length) {
      return true;
    }
  }

  return false;
};

const tokenScore = (name, words, token) => {
  if (words.some((word) => word.startsWith(token))) {
    return wordStartScore;
  }
  if (name.includes(token)) {
    return containsScore;
  }
  return fuzzyMatch(name, token) ? fuzzyScore : 0;
};

export const filterFamilyTrees = (families, query) => {
  const tokens = wordsOf(normalize(query));
  if (!tokens.length) {
    return families;
  }

  const matches = families
    .map((family, index) => {
      const name = normalize(family.name);
      const words = wordsOf(name);
      const scores = tokens.map((token) => tokenScore(name, words, token));
      return { family, index, lowest: Math.min(...scores), score: scores.reduce((sum, score) => sum + score, 0) };
    })
    .filter(({ lowest }) => lowest > 0);
  const exact = matches.filter(({ lowest }) => lowest >= containsScore);

  return (exact.length ? exact : matches)
    .sort((first, second) => second.score - first.score || first.index - second.index)
    .map(({ family }) => family);
};

export const personLinkFrom = (search) => {
  const params = new URLSearchParams(search);
  const personId = params.get('person');
  return personId ? { personId, edit: params.has('edit') } : null;
};

export const familyLinkFrom = (search) => new URLSearchParams(search).get('family') || '';

export const familyTreePath = (familyId) => `/?family=${familyId}`;

export const documentsPagePath = '/documents';

export const isDocumentsPage = (pathname) => pathname.replace(/\/$/, '') === documentsPagePath;

export const documentPageFrom = (pathname) => pathname.match(documentPagePattern)?.[1] ?? null;

export const documentPagePath = (documentId) => `${documentsPagePath}/${documentId}`;

export const documentGroupPath = (groupId) => `${documentsPagePath}?group=${groupId}`;

export const documentGroupFrom = (search) => Number(new URLSearchParams(search).get('group')) || null;

export const personPageFrom = (pathname) => pathname.match(personPagePattern)?.[1] ?? null;

export const personPagePath = (personId) => `/people/${personId}`;

export const personTreePath = (personId) => `/?person=${personId}`;

export const readSelectedFamilyId = (storage) => (
  storage.getItem(selectedFamilyStorageKey) || ''
);

export const writeSelectedFamilyId = (storage, familyId) => {
  if (familyId) {
    storage.setItem(selectedFamilyStorageKey, familyId);
    return;
  }

  storage.removeItem(selectedFamilyStorageKey);
};
