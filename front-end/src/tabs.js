const steps = { ArrowLeft: -1, ArrowRight: 1 };

export const tabElementId = (id, tabId) => `${id}-tab-${tabId}`;
export const panelElementId = (id, tabId) => `${id}-panel-${tabId}`;

export const neighbourTab = (tabs, selected, key) => {
  if (!steps[key]) return null;
  const index = tabs.findIndex(({ id }) => id === selected);
  return tabs.at((index + steps[key]) % tabs.length).id;
};
