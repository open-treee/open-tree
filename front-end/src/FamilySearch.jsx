import PropTypes from 'prop-types';
import NameSearch from './NameSearch';
import { PersonAvatars } from './PersonAvatar';
import { lifeYears } from './relativeActions';
import { searchFamilies } from './useRemoteSearch';

const avatarSize = 44;
const searchLimit = 50;

function FamilySearch({ label, onSelect, isSaving, initialQuery }) {
  return (
    <NameSearch
      label={label}
      search={searchFamilies}
      limit={searchLimit}
      emptyText="No family with this name in the tree."
      isSaving={isSaving}
      initialQuery={initialQuery}
      renderResult={(family) => (
        <button type="button" disabled={isSaving} onClick={() => onSelect(family)}>
          <PersonAvatars people={family.people} size={avatarSize} />
          <span>
            <strong>{family.name}</strong>
            <span className="person-facts">
              {family.people.map((person, index) => (
                <span key={`${person.name}-${index}`}>
                  {[person.name, person.maiden_name && `(${person.maiden_name})`, lifeYears(person)].filter(Boolean).join(' ')}
                </span>
              ))}
            </span>
          </span>
        </button>
      )}
    />
  );
}

FamilySearch.propTypes = {
  label: PropTypes.string.isRequired,
  onSelect: PropTypes.func.isRequired,
  isSaving: PropTypes.bool.isRequired,
  initialQuery: PropTypes.string,
};

export default FamilySearch;
