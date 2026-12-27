import { useState } from 'react';
import PropTypes from 'prop-types';
import InstagramPersonMatches from './InstagramPersonMatches';
import { searchPeople, useRemoteSearch } from './useRemoteSearch';

function ExistingInstagramPersonSearch({ initialQuery, onAssign, onCancel, isSaving }) {
  const [query, setQuery] = useState(initialQuery);
  const { results, isSearching, hasError } = useRemoteSearch(query, searchPeople);

  return (
    <div className="pending-instagram-search import-modal-form">
      <label>
        Search the tree
        <input
          type="search"
          placeholder="First, last, or maiden name"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          autoFocus
          disabled={isSaving}
        />
      </label>
      {isSearching && <p role="status">Searching…</p>}
      {hasError && <p className="import-modal-error" role="alert">Could not search the tree. Try changing the search.</p>}
      {!isSearching && !hasError && query.trim() && (
        results.length ? (
          <InstagramPersonMatches people={results} onAssign={onAssign} isSaving={isSaving} />
        ) : <p role="status">No matching people.</p>
      )}
      <div className="pending-instagram-actions">
        <button type="button" className="import-modal-secondary" onClick={onCancel} disabled={isSaving}>Cancel search</button>
      </div>
    </div>
  );
}

ExistingInstagramPersonSearch.propTypes = {
  initialQuery: PropTypes.string.isRequired,
  onAssign: PropTypes.func.isRequired,
  onCancel: PropTypes.func.isRequired,
  isSaving: PropTypes.bool.isRequired,
};

export default ExistingInstagramPersonSearch;
