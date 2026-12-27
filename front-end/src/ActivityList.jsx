import PropTypes from 'prop-types';
import PersonAvatar from './PersonAvatar';
import { activityTitle, fieldLabel, formatValue, groupByDay } from './activityFeed';

const timeOf = (createdAt) => new Date(createdAt).toLocaleTimeString(undefined, { hour: '2-digit', minute: '2-digit' });

function ActivityChanges({ activity }) {
  if (!activity.changes.length) {
    return activity.action === 'updated'
      ? <p className="activity-item-note">What changed was not recorded before the feed existed.</p>
      : null;
  }
  return (
    <ul className="activity-item-changes">
      {activity.changes.map(({ field, from, to }) => (
        <li key={field}>
          <span className="activity-item-field">{fieldLabel(field)}</span>
          {' '}
          <del>{formatValue(from)}</del>
          {' → '}
          <ins>{formatValue(to)}</ins>
        </li>
      ))}
    </ul>
  );
}

const activityShape = PropTypes.shape({
  id: PropTypes.number.isRequired,
  action: PropTypes.string.isRequired,
  subject_type: PropTypes.string.isRequired,
  subject_name: PropTypes.string.isRequired,
  created_at: PropTypes.string.isRequired,
  admin_user: PropTypes.string,
  person: PropTypes.shape({
    id: PropTypes.string.isRequired,
    name: PropTypes.string,
    deleted: PropTypes.bool,
    avatar_url: PropTypes.string,
  }),
  changes: PropTypes.arrayOf(PropTypes.shape({ field: PropTypes.string.isRequired })).isRequired,
});

ActivityChanges.propTypes = { activity: activityShape.isRequired };

// Feed entries under one heading per day. With onOpenPerson, each entry about a person can open them in the tree.
function ActivityList({ activities, onOpenPerson = null }) {
  return groupByDay(activities).map(({ day, activities: dayActivities }) => (
    <section key={day} className="activity-day">
      <h4>{day}</h4>
      <ul className="activity-list">
        {dayActivities.map((activity) => (
          <li key={activity.id} className={`activity-item activity-item--${activity.action}`}>
            <PersonAvatar url={activity.person?.avatar_url} name={activity.person?.name || activity.subject_name} size={36} />
            <div className="activity-item-body">
              <p className="activity-item-title">
                <strong>{activityTitle(activity)}</strong>
                {' '}
                {activity.subject_name}
              </p>
              <p className="activity-item-meta">
                {timeOf(activity.created_at)}
                {activity.admin_user && ` · ${activity.admin_user}`}
                {activity.person && activity.subject_type !== 'Person' && ` · ${activity.person.name}`}
              </p>
              <ActivityChanges activity={activity} />
              {onOpenPerson && activity.person && !activity.person.deleted && (
                <button type="button" className="activity-item-open" onClick={() => onOpenPerson(activity.person.id)}>
                  Show in tree
                </button>
              )}
            </div>
          </li>
        ))}
      </ul>
    </section>
  ));
}

ActivityList.propTypes = {
  activities: PropTypes.arrayOf(activityShape).isRequired,
  onOpenPerson: PropTypes.func,
};

export default ActivityList;
