import { useCallback, useEffect, useState } from 'react';
import axios from './axiosConfig';

const emptyFeed = { activities: [], nextBefore: null };

// A page of the changes feed at `path`, more on loadMore(). Changing the filters starts over.
export const useActivities = (path, { actionType = '', subjectType = '', enabled = true } = {}) => {
  const [feed, setFeed] = useState(emptyFeed);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState('');

  const load = useCallback(async (before, signal) => {
    setIsLoading(true);
    setError('');
    try {
      const params = { action_type: actionType || undefined, subject_type: subjectType || undefined, before };
      const { data } = await axios.get(path, { params, signal });
      setFeed((current) => ({
        activities: before ? [...current.activities, ...data.activities] : data.activities,
        nextBefore: data.next_before,
      }));
    } catch (requestError) {
      if (!signal?.aborted) {
        setError(requestError.response?.data?.error || 'Could not load the changes. Try again.');
      }
    } finally {
      if (!signal?.aborted) {
        setIsLoading(false);
      }
    }
  }, [path, actionType, subjectType]);

  useEffect(() => {
    if (!enabled) {
      return undefined;
    }
    const controller = new AbortController();
    setFeed(emptyFeed);
    load(undefined, controller.signal);
    return () => controller.abort();
  }, [enabled, load]);

  const loadMore = () => {
    if (feed.nextBefore && !isLoading) {
      load(feed.nextBefore);
    }
  };

  return { ...feed, isLoading, error, loadMore, reload: () => load(undefined) };
};
