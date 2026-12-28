import { useCallback, useEffect, useRef, useState } from 'react';
import axios from './axiosConfig';

export const documentsPath = '/api/documents';
export const documentGroupsPath = '/api/document_groups';

export const useDocuments = (field, ownerId) => {
  const [library, setLibrary] = useState(null);
  const [error, setError] = useState('');
  const latestRequest = useRef(null);

  const load = useCallback(async () => {
    latestRequest.current?.abort();
    latestRequest.current = new AbortController();
    const { signal } = latestRequest.current;
    const options = { params: field && { [field]: ownerId }, signal };
    try {
      const [documents, groups] = await Promise.all([documentsPath, documentGroupsPath].map((path) => axios.get(path, options)));
      setLibrary({ documents: documents.data, groups: groups.data });
      setError('');
    } catch {
      if (!signal.aborted) setError('Could not load the documents. Refresh the page.');
    }
  }, [field, ownerId]);

  useEffect(() => {
    load();
    return () => latestRequest.current.abort();
  }, [load]);

  return { library, error, reload: load };
};
