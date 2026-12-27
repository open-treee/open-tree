import { useCallback, useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { personName } from './avatarInitials';
import PersonAvatar from './PersonAvatar';
import { useRemoteSearch } from './useRemoteSearch';

function DescendantSearchModal({ ancestorId, ancestorName, onOpenPerson, onClose }) {
  const dialogRef = useRef(null);
  const searchInputRef = useRef(null);
  const titleId = useId();
  const [query, setQuery] = useState('');
  const [isOpening, setIsOpening] = useState(false);
  const [openError, setOpenError] = useState('');

  const search = useCallback(
    async (q) => (await axios.get(`/api/people/${ancestorId}/descendants`, { params: { q } })).data,
    [ancestorId],
  );
  const { results, isSearching, hasError } = useRemoteSearch(query, search);

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    searchInputRef.current.focus();
    return () => dialog.close();
  }, []);

  const close = () => {
    dialogRef.current.close();
    onClose();
  };

  const dismiss = (event) => {
    event.preventDefault();
    if (!isOpening) close();
  };

  const openPerson = async (personId) => {
    setIsOpening(true);
    setOpenError('');
    try {
      await onOpenPerson(personId);
      close();
    } catch (error) {
      setOpenError(error.response?.data?.error || error.message);
      setIsOpening(false);
    }
  };

  return (
    <dialog
      ref={dialogRef}
      className="import-modal"
      aria-labelledby={titleId}
      onCancel={dismiss}
      onKeyDown={(event) => {
        if (event.key === 'Escape') dismiss(event);
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>Search descendants of {ancestorName}</h3>
        <button type="button" className="import-modal-close" aria-label="Close" disabled={isOpening} onClick={close}>
          ✕
        </button>
      </div>
      <div className="import-modal-form">
        <label>
          Name or UUID
          <input
            ref={searchInputRef}
            type="search"
            value={query}
            disabled={isOpening}
            onChange={(event) => {
              setQuery(event.target.value);
              setOpenError('');
            }}
          />
        </label>
        {isSearching && <p className="import-modal-subtitle" role="status">Searching…</p>}
        {hasError && <p className="import-modal-error" role="alert">Could not search descendants. Try changing the search.</p>}
        {openError && <p className="import-modal-error" role="alert">{openError}</p>}
        {!isSearching && !hasError && query.trim() && (results.length ? (
          <div className="existing-parent-results">
            {results.map((person) => {
              const name = personName(person) || 'Unknown';
              return (
                <button type="button" key={person.id} disabled={isOpening} onClick={() => openPerson(person.id)}>
                  <span aria-hidden="true"><PersonAvatar url={person.avatar_url} name={name} /></span>
                  <span>{name}{person.birth_date ? `, ${person.birth_date}` : ''}</span>
                </button>
              );
            })}
          </div>
        ) : <p className="import-modal-subtitle" role="status">No matching descendants.</p>)}
      </div>
    </dialog>
  );
}

DescendantSearchModal.propTypes = {
  ancestorId: PropTypes.string.isRequired,
  ancestorName: PropTypes.string.isRequired,
  onOpenPerson: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default DescendantSearchModal;
