import { useState } from 'react';
import PropTypes from 'prop-types';
import AuthorFields from './AuthorFields';
import { postPhotoForm } from './photoRequests';
import { networkNames, reactions } from './socialNetworks';
import { useRequest } from './useRequest';

function PhotoLikeForm({ path, onSaved, onClose }) {
  const [hasAuthor, setHasAuthor] = useState(false);
  const { isSaving, error, send } = useRequest();

  const save = (event) => {
    event.preventDefault();
    if (!hasAuthor) return;

    const form = new FormData(event.currentTarget);
    send(async () => onSaved(await postPhotoForm(path, form)));
  };

  return (
    <form onSubmit={save} aria-busy={isSaving}>
      <fieldset className="person-action-form" disabled={isSaving}>
        <div className="person-action-fields">
          <label>
            Social network
            <select name="photo_like[network]">
              {Object.entries(networkNames).map(([network, name]) => <option key={network} value={network}>{name}</option>)}
            </select>
          </label>
          <label>
            Reaction
            <select name="photo_like[reaction]">
              {Object.entries(reactions).map(([reaction, { label, emoji }]) => (
                <option key={reaction} value={reaction}>{emoji} {label}</option>
              ))}
            </select>
          </label>
        </div>
        <AuthorFields prefix="photo_like" label="Who liked this photo?" isSaving={isSaving} onReadyChange={setHasAuthor} />
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        <div className="person-photo-actions">
          <button type="submit" className="import-modal-primary" disabled={!hasAuthor}>{isSaving ? 'Saving…' : 'Save like'}</button>
          <button type="button" className="import-modal-secondary" onClick={onClose}>Cancel</button>
        </div>
      </fieldset>
    </form>
  );
}

PhotoLikeForm.propTypes = {
  path: PropTypes.string.isRequired,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default PhotoLikeForm;
