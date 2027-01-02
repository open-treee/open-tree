import PropTypes from 'prop-types';
import { personName } from './avatarInitials';
import NameSearch from './NameSearch';
import PersonAvatar from './PersonAvatar';
import PersonFacts from './PersonFacts';
import { searchPeople } from './useRemoteSearch';

const avatarSize = 44;
const searchLimit = 10;

function PersonSearch({ label, onSelect, onUseName, isSaving, initialQuery, takenIds = [], takenNote = '' }) {
  return (
    <NameSearch
      label={label}
      search={searchPeople}
      limit={searchLimit}
      emptyText="No one with this name in the tree."
      isSaving={isSaving}
      initialQuery={initialQuery}
      renderAction={onUseName && ((typedName) => (
        <button type="button" className="person-search-name" disabled={isSaving} onClick={() => onUseName(typedName)}>
          <strong>Use “{typedName}”</strong>
          <span>Only the name, without a person in the tree</span>
        </button>
      ))}
      renderResult={(person) => {
        const name = personName(person);
        const isTaken = takenIds.includes(person.id);
        return (
          <button type="button" disabled={isSaving || isTaken} onClick={() => onSelect(person)}>
            <PersonAvatar url={person.avatar_url} name={name} size={avatarSize} />
            <span>
              <strong>{name}{person.maiden_name && ` (${person.maiden_name})`}</strong>
              {isTaken && <em>{takenNote}</em>}
              <PersonFacts person={person} />
            </span>
          </button>
        );
      }}
    />
  );
}

PersonSearch.propTypes = {
  label: PropTypes.string.isRequired,
  onSelect: PropTypes.func.isRequired,
  onUseName: PropTypes.func,
  isSaving: PropTypes.bool.isRequired,
  initialQuery: PropTypes.string,
  takenIds: PropTypes.arrayOf(PropTypes.string),
  takenNote: PropTypes.string,
};

export default PersonSearch;
