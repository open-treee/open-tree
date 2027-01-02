import { useState } from 'react';
import PropTypes from 'prop-types';
import Icon from './Icon';
import MergeDuplicateModal from './MergeDuplicateModal';
import PersonAvatar from './PersonAvatar';
import PersonFacts from './PersonFacts';
import { personPagePath, personTreePath } from './familyTreeSelection';

const avatarSize = 56;

function PersonDuplicates({ person, duplicates, onMerged }) {
  const [merging, setMerging] = useState(null);
  const [mergedName, setMergedName] = useState('');

  const finishMerge = async () => {
    await onMerged();
    setMergedName(merging.name);
    setMerging(null);
  };

  return (
    <section className="person-page-card" id="duplicates">
      <h2>Possible duplicates {duplicates.length > 0 && <span>{duplicates.length}</span>}</h2>
      {mergedName && <p className="person-action-note" role="status">Merged with {mergedName}.</p>}
      {!duplicates.length && <p className="person-action-note">No one else in the tree has a similar name and the same birth date.</p>}
      <ul className="duplicate-cards" hidden={!duplicates.length}>
        {duplicates.map((duplicate) => (
          <li key={duplicate.id}>
            <PersonAvatar url={duplicate.avatar_url} name={duplicate.name} size={avatarSize} />
            <div>
              <a href={personPagePath(duplicate.id)} target="_blank"><strong>{duplicate.name}</strong></a>
              <span className={`duplicate-reason ${duplicate.same_birth_date ? 'duplicate-reason--strong' : ''}`}>
                {duplicate.same_birth_date ? 'Similar name, same birth date' : 'Same name, birth date not known'}
              </span>
              {duplicate.shared_relatives.length > 0 && (
                <span className="duplicate-reason duplicate-reason--strong">Same relatives: {duplicate.shared_relatives.join(', ')}</span>
              )}
              <PersonFacts person={duplicate} />
              <a href={personTreePath(duplicate.id)} target="_blank">Show in tree</a>
            </div>
            {!person.deleted && (
              <button
                type="button"
                className="duplicate-merge"
                title="Merge into the person on this page"
                aria-label={`Merge ${duplicate.name} into ${person.name}`}
                onClick={() => setMerging(duplicate)}
              >
                <Icon name="merge" />Merge
              </button>
            )}
          </li>
        ))}
      </ul>
      {merging && (
        <MergeDuplicateModal person={person} duplicate={merging} onMerged={finishMerge} onClose={() => setMerging(null)} />
      )}
    </section>
  );
}

PersonDuplicates.propTypes = {
  person: PropTypes.shape({ name: PropTypes.string.isRequired, deleted: PropTypes.bool.isRequired }).isRequired,
  duplicates: PropTypes.arrayOf(PropTypes.shape({
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    same_birth_date: PropTypes.bool.isRequired,
    shared_relatives: PropTypes.arrayOf(PropTypes.string).isRequired,
  })).isRequired,
  onMerged: PropTypes.func.isRequired,
};

export default PersonDuplicates;
