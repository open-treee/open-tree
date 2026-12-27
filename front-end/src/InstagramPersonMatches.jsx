import { Fragment } from 'react';
import PropTypes from 'prop-types';
import { personName } from './avatarInitials';
import PersonAvatar from './PersonAvatar';

const relativeRows = ({ father, mother, spouses, children }) => [
  ['Father', [father]],
  ['Mother', [mother]],
  ['Spouse', spouses],
  ['Children', children],
].map(([label, people]) => [label, people.filter(Boolean)]);

function InstagramPersonMatches({ people, onAssign, isSaving }) {
  return (
    <div className="pending-instagram-matches">
      {people.map((person) => {
        const name = personName(person);
        return (
          <article className="pending-instagram-match" key={person.id}>
            <div className="pending-instagram-match-avatar">
              {person.avatar_url ? <img src={person.avatar_url} alt={`Tree avatar for ${name}`} loading="lazy" /> : <span>No photo</span>}
            </div>
            <div>
              <h4>{name}</h4>
              {person.matchLabel && <p>{person.matchLabel}</p>}
              <dl>
                <dt>Maiden name</dt>
                <dd>{person.maiden_name || 'Unknown'}</dd>
                {relativeRows(person.relatives).map(([label, relatives]) => (
                  <Fragment key={label}>
                    <dt>{label}</dt>
                    <dd>
                      {relatives.length ? relatives.map((relative) => (
                        <span className="pending-instagram-relative" key={relative.id}>
                          <PersonAvatar url={relative.avatar_url} name={relative.name} />
                          {relative.name}
                        </span>
                      )) : 'Unknown'}
                    </dd>
                  </Fragment>
                ))}
              </dl>
              <button type="button" className="import-modal-primary" onClick={() => onAssign(person.id)} disabled={isSaving}>
                Assign Instagram
              </button>
            </div>
          </article>
        );
      })}
    </div>
  );
}

const relativeShape = PropTypes.shape({
  id: PropTypes.string.isRequired,
  name: PropTypes.string.isRequired,
  avatar_url: PropTypes.string,
});

InstagramPersonMatches.propTypes = {
  people: PropTypes.arrayOf(PropTypes.shape({
    id: PropTypes.string.isRequired,
    avatar_url: PropTypes.string,
    matchLabel: PropTypes.string,
    maiden_name: PropTypes.string,
    relatives: PropTypes.shape({
      father: relativeShape,
      mother: relativeShape,
      spouses: PropTypes.arrayOf(relativeShape).isRequired,
      children: PropTypes.arrayOf(relativeShape).isRequired,
    }).isRequired,
  })).isRequired,
  onAssign: PropTypes.func.isRequired,
  isSaving: PropTypes.bool.isRequired,
};

export default InstagramPersonMatches;
