import { useRef, useState } from 'react';
import PropTypes from 'prop-types';
import ActivityList from './ActivityList';
import { useActivities } from './useActivities';
import { useDismissOnOutsideClick } from './useDismissOnOutsideClick';
import { actionLabel, feedActions, feedSubjects, subjectLabel } from './activityFeed';

// The whole family's changes, newest first: what was added, changed, deleted or restored, and by whom.
function ActivityFeedPage({ onClose, onOpenPerson }) {
  const pageRef = useRef(null);
  const [actionType, setActionType] = useState('');
  const [subjectType, setSubjectType] = useState('');
  const { activities, nextBefore, isLoading, error, loadMore, reload } = useActivities('/api/activities', {
    actionType,
    subjectType,
  });

  useDismissOnOutsideClick(true, pageRef, onClose);

  return (
    <div className="person-action-overlay" role="dialog" aria-modal="true" aria-labelledby="activity-feed-title">
      <div className="person-action-modal activity-feed" ref={pageRef}>
        <div className="person-action-header">
          <div>
            <span className="person-action-kicker">Family tree</span>
            <h3 id="activity-feed-title">Changes</h3>
          </div>
          <button type="button" onClick={onClose} aria-label="Close">✕</button>
        </div>
        <div className="activity-feed-filters">
          <div className="activity-feed-chips" role="group" aria-label="What happened">
            {['', ...feedActions].map((action) => (
              <button
                type="button"
                key={action || 'all'}
                aria-pressed={actionType === action}
                className={actionType === action ? 'is-selected' : ''}
                onClick={() => setActionType(action)}
              >
                {action ? actionLabel(action) : 'All'}
              </button>
            ))}
          </div>
          <label>
            Show
            <select value={subjectType} onChange={(event) => setSubjectType(event.target.value)}>
              <option value="">Everything</option>
              {feedSubjects.map((subject) => (
                <option key={subject} value={subject}>{`${subjectLabel(subject)}s`}</option>
              ))}
            </select>
          </label>
          <button type="button" className="activity-feed-refresh" onClick={reload} disabled={isLoading}>
            Refresh
          </button>
        </div>
        <div className="activity-feed-body" aria-busy={isLoading}>
          <ActivityList activities={activities} onOpenPerson={onOpenPerson} />
          {!isLoading && !error && !activities.length && <p className="person-action-note">Nothing here yet.</p>}
          {error && <p className="person-action-error" role="alert">{error}</p>}
          {isLoading && <p className="person-action-note" role="status">Loading…</p>}
          {nextBefore && !isLoading && (
            <button type="button" className="activity-feed-more" onClick={loadMore}>Show older changes</button>
          )}
        </div>
      </div>
    </div>
  );
}

ActivityFeedPage.propTypes = {
  onClose: PropTypes.func.isRequired,
  onOpenPerson: PropTypes.func.isRequired,
};

export default ActivityFeedPage;
