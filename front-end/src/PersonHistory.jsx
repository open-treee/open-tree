import { useState } from 'react';
import PropTypes from 'prop-types';
import ActivityList from './ActivityList';
import { useActivities } from './useActivities';

// One person's changes, their couples' and photos', loaded when the section opens.
function PersonHistory({ personId }) {
  const [isOpen, setIsOpen] = useState(false);
  const { activities, nextBefore, isLoading, error, loadMore } = useActivities(`/api/people/${personId}/activities`, {
    enabled: isOpen,
  });

  return (
    <details className="person-history" onToggle={(event) => setIsOpen(event.currentTarget.open)}>
      <summary>History</summary>
      <ActivityList activities={activities} />
      {isOpen && !isLoading && !error && !activities.length && <p className="person-action-note">No changes yet.</p>}
      {error && <p className="person-action-error" role="alert">{error}</p>}
      {isLoading && <p className="person-action-note" role="status">Loading…</p>}
      {nextBefore && !isLoading && (
        <button type="button" className="activity-feed-more" onClick={loadMore}>Show older changes</button>
      )}
    </details>
  );
}

PersonHistory.propTypes = {
  personId: PropTypes.string.isRequired,
};

export default PersonHistory;
