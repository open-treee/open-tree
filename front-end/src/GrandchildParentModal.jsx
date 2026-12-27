import { useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import PersonAvatar from './PersonAvatar';

function GrandchildParentModal({ link, onSaved, onClose }) {
  const dialog = useRef(null);
  const [choices, setChoices] = useState(null);
  const [parentId, setParentId] = useState('');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const path = `/api/people/${link.grandparent_id}/grandchildren/${link.grandchild_id}`;

  useEffect(() => {
    const modal = dialog.current;
    modal.showModal();
    const controller = new AbortController();
    axios.get(path, { signal: controller.signal })
      .then(({ data }) => setChoices(data))
      .catch((requestError) => {
        if (!controller.signal.aborted) setError(requestError.response?.data?.error || 'Could not load parents.');
      });
    return () => {
      controller.abort();
      modal.close();
    };
  }, [path]);

  const save = async (unlink = false) => {
    if (unlink && !window.confirm(`Remove the link between ${link.grandparent_name} and ${link.grandchild_name}? Both people will stay in the tree.`)) return;
    setSaving(true);
    setError('');
    const config = { headers: { 'X-CSRF-Token': choices.csrf_token } };
    try {
      if (unlink) await axios.delete(path, config);
      else await axios.post(`${path}/assign_parent`, { parent_id: parentId }, config);
      await onSaved();
      onClose();
    } catch (requestError) {
      setError(requestError.response?.data?.error || 'Could not save the relationship.');
      setSaving(false);
    }
  };

  return (
    <dialog
      ref={dialog}
      className="import-modal grandchild-parent-modal"
      aria-label="Choose parent"
      onCancel={(event) => {
        event.preventDefault();
        if (!saving) onClose();
      }}
    >
      <div className="import-modal-header">
        <h3>Choose parent for {link.grandchild_name}</h3>
        <button type="button" className="import-modal-close" onClick={onClose} disabled={saving} aria-label="Close">✕</button>
      </div>
      <p className="import-modal-subtitle">Which child of {link.grandparent_name} is the parent?</p>
      {!choices && !error && <p role="status">Loading…</p>}
      {choices && (
        <div className="existing-parent-results">
          {choices.parents.map((parent) => (
            <button
              key={parent.id}
              type="button"
              aria-pressed={parentId === parent.id}
              className={parentId === parent.id ? 'is-selected' : ''}
              disabled={saving}
              onClick={() => setParentId(parent.id)}
            >
              <PersonAvatar name={parent.name} url={parent.avatar_url} />
              {parent.name}{parent.birth_date && ` (${parent.birth_date})`} · {parent.role}
            </button>
          ))}
          {!choices.parents.length && (
            <span>No available parent. Check the known parents or add the missing child to {link.grandparent_name} first.</span>
          )}
        </div>
      )}
      {error && <p role="alert" className="import-modal-error">{error}</p>}
      <div className="person-action-footer">
        <button type="button" className="person-action-delete" disabled={!choices || saving} onClick={() => save(true)}>Remove link</button>
        <button type="button" className="person-action-cancel" disabled={saving} onClick={onClose}>Cancel</button>
        <button type="button" className="person-action-save" disabled={!parentId || saving} onClick={() => save()}>Save</button>
      </div>
    </dialog>
  );
}

GrandchildParentModal.propTypes = {
  link: PropTypes.shape({
    grandparent_id: PropTypes.string.isRequired,
    grandparent_name: PropTypes.string.isRequired,
    grandchild_id: PropTypes.string.isRequired,
    grandchild_name: PropTypes.string.isRequired,
  }).isRequired,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default GrandchildParentModal;
