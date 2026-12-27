import { useRef, useState } from 'react';
import PropTypes from 'prop-types';
import AuthorFields from './AuthorFields';
import { postPhotoForm } from './photoRequests';
import { useRequest } from './useRequest';

function PhotoCommentForm({ photoId, onSaved, onClose }) {
  const bodyRef = useRef(null);
  const [hasAuthor, setHasAuthor] = useState(false);
  const { isSaving, error, send } = useRequest();

  const save = (event) => {
    event.preventDefault();
    if (!hasAuthor) return;

    const form = new FormData(event.currentTarget);
    send(async () => onSaved(await postPhotoForm(`/api/photos/${photoId}/comments`, form)));
  };

  return (
    <form onSubmit={save} aria-busy={isSaving}>
      <fieldset className="person-action-form" disabled={isSaving}>
        <AuthorFields
          prefix="comment"
          label="Whose comment is this?"
          isSaving={isSaving}
          onReadyChange={setHasAuthor}
          onChoose={() => bodyRef.current.focus()}
        />
        <label>Comment<textarea ref={bodyRef} name="comment[body]" required /></label>
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        <div className="person-photo-actions">
          <button type="submit" className="import-modal-primary" disabled={!hasAuthor}>
            {isSaving ? 'Saving…' : 'Save comment'}
          </button>
          <button type="button" className="import-modal-secondary" onClick={onClose}>Cancel</button>
        </div>
      </fieldset>
    </form>
  );
}

PhotoCommentForm.propTypes = {
  photoId: PropTypes.number.isRequired,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default PhotoCommentForm;
