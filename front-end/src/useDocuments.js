import { useCallback, useEffect, useState } from 'react';
import axios from './axiosConfig';

export const documentsPath = '/api/documents';

export const useDocuments = (field, ownerId) => {
  const [documents, setDocuments] = useState(null);
  const [error, setError] = useState('');

  const load = useCallback(async (signal) => {
    try {
      const { data } = await axios.get(documentsPath, { params: field && { [field]: ownerId }, signal });
      setDocuments(data);
      setError('');
    } catch {
      if (!signal?.aborted) setError('Could not load the documents. Refresh the page.');
    }
  }, [field, ownerId]);

  useEffect(() => {
    const controller = new AbortController();
    load(controller.signal);
    return () => controller.abort();
  }, [load]);

  return { documents, error, reload: () => load() };
};
