import { useState } from 'react';

export const useRequest = () => {
  const [isSaving, setIsSaving] = useState(false);
  const [error, setError] = useState('');

  const send = async (request) => {
    if (isSaving) return;
    setIsSaving(true);
    setError('');
    try {
      await request();
    } catch (requestError) {
      setError(requestError.response?.data?.error || 'Could not save the change. Try again.');
    } finally {
      setIsSaving(false);
    }
  };

  return { isSaving, error, send };
};
