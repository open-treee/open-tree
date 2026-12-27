export const overviewId = 'all';

const sharedListLimit = 3;

export const shownKinds = (kinds, selectedId) => (
  selectedId === overviewId ? kinds : kinds.filter(({ id }) => id === selectedId)
);

const foundKinds = (kinds, selectedId) => shownKinds(kinds, selectedId).filter(({ items }) => items.length);

export const searchSections = (kinds, selectedId) => {
  let size = 0;
  return foundKinds(kinds, selectedId).map((kind, _, { length }) => {
    const items = length > 1 ? kind.items.slice(0, sharedListLimit) : kind.items;
    const firstIndex = size;
    size += items.length;
    return { ...kind, items, firstIndex };
  });
};

export const resultCount = (kinds) => {
  const count = kinds.reduce((sum, { items }) => sum + items.length, 0);
  return kinds.some(({ items, limit }) => items.length >= limit) ? `${count}+` : count;
};

export const limitNote = (kinds, selectedId) => {
  const [kind, ...others] = foundKinds(kinds, selectedId);
  if (others.length) {
    const hasMore = [kind, ...others].some(({ items }) => items.length > sharedListLimit);
    return hasMore ? `First ${sharedListLimit} of each shown. Open a tab for the rest.` : '';
  }
  return kind?.items.length >= kind?.limit ? `First ${kind.limit} shown. Type more to narrow the list.` : '';
};
