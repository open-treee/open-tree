import { useRef } from 'react';
import PropTypes from 'prop-types';
import { photoFileTypes } from './photoFiles';
import { deletePhotoResource, postPhotoForm } from './photoRequests';
import { useRequest } from './useRequest';

function PhotoBackSide({ photo, onChange }) {
  const input = useRef(null);
  const { isSaving, error, send } = useRequest();
  const path = `/api/photos/${photo.id}/back`;
  const idleLabel = photo.back_url ? 'Replace' : 'Add back side';

  const upload = ({ target }) => {
    const [file] = target.files;
    if (!file) return;

    const form = new FormData();
    form.set('back', file);
    target.value = '';
    send(async () => onChange((await postPhotoForm(path, form)).back_url));
  };

  const remove = () => {
    if (!window.confirm('Delete the back side of this photo?')) return;
    send(async () => {
      await deletePhotoResource(path);
      onChange(null);
    });
  };

  return (
    <section>
      <div className="photo-panel-heading">
        <h3>Back side</h3>
        <span className="photo-back-actions">
          <button type="button" className="photo-panel-link" disabled={isSaving} onClick={() => input.current.click()}>
            {isSaving ? 'Saving…' : idleLabel}
          </button>
          {photo.back_url && (
            <button type="button" className="photo-panel-link" disabled={isSaving} onClick={remove}>Delete</button>
          )}
        </span>
      </div>
      <input ref={input} type="file" accept={photoFileTypes} hidden aria-label="Back side" onChange={upload} />
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      <p className="person-action-note">
        {photo.back_url ? 'Turn the photo over with the switch below it.' : 'Add a scan of the back, for example with a caption or a date.'}
      </p>
    </section>
  );
}

PhotoBackSide.propTypes = {
  photo: PropTypes.shape({ id: PropTypes.number.isRequired, back_url: PropTypes.string }).isRequired,
  onChange: PropTypes.func.isRequired,
};

export default PhotoBackSide;
