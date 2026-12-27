import { useState } from 'react';
import PropTypes from 'prop-types';
import { useRemoteSearch } from './useRemoteSearch';

function NameSearch({ label, search, limit, emptyText, isSaving, initialQuery = '', renderAction, renderResult }) {
  const [query, setQuery] = useState(initialQuery);
  const { results, isSearching, hasError } = useRemoteSearch(query, search);
  const name = query.trim();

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
      {name && renderAction?.(name)}
      {hasError && <p className="import-modal-error" role="alert">Could not search the tree. Try changing the search.</p>}
      {isSearching && !results.length && <p className="person-action-note" role="status">Searching…</p>}
      {name && !isSearching && !hasError && !results.length && (
        <p className="person-action-note" role="status">{emptyText}</p>
      )}
      {name && results.length > 0 && (
        <ul className="person-search-results" data-stale={isSearching}>
          {results.map((result) => <li key={result.id}>{renderResult(result)}</li>)}
        </ul>
      )}
      {name && results.length >= limit && (
        <p className="person-action-note">Only the first {limit} matches are shown. Type more of the name to narrow the list.</p>
      )}
    </div>
  );
}

NameSearch.propTypes = {
  label: PropTypes.string.isRequired,
  search: PropTypes.func.isRequired,
  limit: PropTypes.number.isRequired,
  emptyText: PropTypes.string.isRequired,
  isSaving: PropTypes.bool.isRequired,
  initialQuery: PropTypes.string,
  renderAction: PropTypes.func,
  renderResult: PropTypes.func.isRequired,
};

export default NameSearch;
