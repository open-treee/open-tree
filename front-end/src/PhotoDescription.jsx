import { useState } from 'react';
import PropTypes from 'prop-types';
import { patchPhotoForm } from './photoRequests';

function PhotoDescription({ path = null, description = null, onSaved }) {
  const [isEditing, setIsEditing] = useState(false);
  const [isSaving, setIsSaving] = useState(false);
  const [error, setError] = useState('');

  const save = async (event) => {
    event.preventDefault();
    if (isSaving) return;

    const form = new FormData(event.currentTarget);
    setError('');
    setIsSaving(true);
    try {
      onSaved(await patchPhotoForm(path, form));
      setIsEditing(false);
    } catch (saveError) {
      setError(saveError.response?.data?.error || 'Could not save the description. Try again.');
    } finally {
      setIsSaving(false);
    }
  };

  const closeForm = () => {
    setIsEditing(false);
    setError('');
  };

  if (isEditing) {
    return (
      <form onSubmit={save} aria-busy={isSaving}>
        <fieldset className="person-action-form" disabled={isSaving}>
          <label>
            Description
            <textarea name="photo[description]" defaultValue={description || ''} autoFocus />
          </label>
          {error && <p className="import-modal-error" role="alert">{error}</p>}
          <div className="person-photo-actions">
            <button type="submit" className="import-modal-primary">
              {isSaving ? 'Saving…' : 'Save description'}
            </button>
            <button type="button" className="import-modal-secondary" onClick={closeForm}>Cancel</button>
          </div>
        </fieldset>
      </form>
    );
  }

  return (
    <div className="person-photo-description">
      {description && <p>{description}</p>}
      {path && (
        <button type="button" className="photo-panel-link" onClick={() => setIsEditing(true)}>
          {description ? 'Edit description' : 'Add a description'}
        </button>
      )}
    </div>
  );
}

PhotoDescription.propTypes = {
  path: PropTypes.string,
  description: PropTypes.string,
  onSaved: PropTypes.func.isRequired,
};

export default PhotoDescription;
