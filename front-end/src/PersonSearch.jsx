import { useState } from 'react';
import PropTypes from 'prop-types';
import { personName } from './avatarInitials';
import PersonAvatar from './PersonAvatar';
import PersonFacts from './PersonFacts';
import { searchPeople, useRemoteSearch } from './useRemoteSearch';

const avatarSize = 44;
const searchLimit = 10;

function PersonSearch({ label, onSelect, onUseName, isSaving, initialQuery = '', takenIds = [], takenNote = '' }) {
  const [query, setQuery] = useState(initialQuery);
  const { results, isSearching, hasError } = useRemoteSearch(query, searchPeople);
  const hasQuery = Boolean(query.trim());

  return (
    <div className="person-search" aria-busy={isSaving}>
      <label>
        {label}
        <input
          type="search"
          placeholder="First, last or maiden name"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          autoFocus
        />
      </label>
      {onUseName && hasQuery && (
        <button type="submit" className="person-search-name" disabled={isSaving} onClick={() => onUseName(query.trim())}>
          <strong>Use “{query.trim()}”</strong>
          <span>Only the name, without a person in the tree</span>
        </button>
      )}
      {hasError && <p className="import-modal-error" role="alert">Could not search the tree. Try changing the search.</p>}
      {isSearching && !results.length && <p className="person-action-note" role="status">Searching…</p>}
      {hasQuery && !isSearching && !hasError && !results.length && (
        <p className="person-action-note" role="status">No one with this name in the tree.</p>
      )}
      {hasQuery && results.length > 0 && (
        <ul className="person-search-results" data-stale={isSearching}>
          {results.map((person) => {
            const name = personName(person);
            const isTaken = takenIds.includes(person.id);
            return (
              <li key={person.id}>
                <button type="button" disabled={isSaving || isTaken} onClick={() => onSelect(person)}>
                  <PersonAvatar url={person.avatar_url} name={name} size={avatarSize} />
                  <span>
                    <strong>{name}{person.maiden_name && ` (${person.maiden_name})`}</strong>
                    {isTaken && <em>{takenNote}</em>}
                    <PersonFacts person={person} />
                  </span>
                </button>
              </li>
            );
          })}
        </ul>
      )}
      {hasQuery && results.length >= searchLimit && (
        <p className="person-action-note">Only the first {searchLimit} matches are shown. Type more of the name to narrow the list.</p>
      )}
    </div>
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
