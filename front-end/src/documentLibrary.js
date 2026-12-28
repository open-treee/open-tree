import { everyDocument, ownerKind } from './documentOwners.js';

export const documentsByFolder = (documents) => [...documents.reduce((folders, document) => {
  const folder = document.folder || '';
  return folders.set(folder, [...(folders.get(folder) || []), document]);
}, new Map())].map(([folder, items]) => ({ folder, items }));

export const filterLibrary = ({ documents, groups }, filterId) => {
  const isShown = ({ owner }) => filterId === everyDocument || ownerKind(owner) === filterId;
  return { documents: documents.filter(isShown), groups: groups.filter(isShown) };
};

export const countDocuments = ({ documents, groups }) => (
  groups.reduce((count, group) => count + group.documents.length, documents.length)
);
