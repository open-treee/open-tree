import { useState } from 'react';
import PropTypes from 'prop-types';
import PersonSearch from './PersonSearch';
import { photoCount } from './photoFiles';
import { deletePhotoResource, patchPhotoForm } from './photoRequests';
import { useRequest } from './useRequest';

function PhotoAlbumActions({ album, path, canAssign, onAddPhotos, onChanged }) {
  const [openForm, setOpenForm] = useState(null);
  const { isSaving, error, send } = useRequest();
  const size = album.photos.length;
  const closeForm = () => setOpenForm(null);
  const toggleForm = (form) => setOpenForm((current) => (current === form ? null : form));

  const change = (request) => send(async () => {
    await request();
    closeForm();
    onChanged();
  });

  const update = (attributes) => change(() => patchPhotoForm(path, { album: attributes }));

  const rename = (event) => {
    event.preventDefault();
    update({ title: new FormData(event.currentTarget).get('title') });
  };

  const formButton = (form, label) => (
    <button type="button" className="import-modal-secondary" aria-expanded={openForm === form} onClick={() => toggleForm(form)}>
      {label}
    </button>
  );

  return (
    <div className="photo-album-tools">
      <div className="person-photo-actions">
        <button type="button" className="import-modal-secondary" onClick={onAddPhotos}>Add photos to album</button>
        {formButton('rename', 'Rename')}
        {canAssign && formButton('assign', 'Assign album to person')}
        {formButton('delete', 'Delete album')}
        {album.facebook_url && <a href={album.facebook_url} target="_blank" rel="noreferrer">Facebook source</a>}
      </div>
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {openForm === 'rename' && (
        <form className="import-modal-form photo-album-form" onSubmit={rename}>
          <label>
            Album title
            <input name="title" defaultValue={album.title} required autoFocus disabled={isSaving} />
          </label>
          <div className="person-photo-actions">
            <button type="submit" className="import-modal-primary" disabled={isSaving}>{isSaving ? 'Saving…' : 'Save'}</button>
            <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={closeForm}>Cancel</button>
          </div>
        </form>
      )}
      {openForm === 'assign' && (
        <PersonSearch label="Whose album is this?" isSaving={isSaving} onSelect={({ id }) => update({ person_id: id })} />
      )}
      {openForm === 'delete' && (
        <div className="photo-album-form" role="group" aria-label={`Delete ${album.title}`}>
          <p>
            Delete the album “{album.title}”?
            {size > 0 && ' You can keep its photos outside the album. Photos deleted with it cannot be restored.'}
          </p>
          <div className="person-photo-actions">
            <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={() => change(() => deletePhotoResource(path))}>
              {size ? 'Delete album, keep photos' : 'Delete album'}
            </button>
            {size > 0 && (
              <button
                type="button"
                className="person-photo-delete"
                disabled={isSaving}
                onClick={() => change(() => deletePhotoResource(`${path}?with_photos=true`))}
              >
                Delete album and {photoCount(size)}
              </button>
            )}
            <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={closeForm}>Cancel</button>
          </div>
        </div>
      )}
    </div>
  );
}

PhotoAlbumActions.propTypes = {
  album: PropTypes.shape({
    title: PropTypes.string.isRequired,
    facebook_url: PropTypes.string,
    photos: PropTypes.arrayOf(PropTypes.object).isRequired,
  }).isRequired,
  path: PropTypes.string.isRequired,
  canAssign: PropTypes.bool,
  onAddPhotos: PropTypes.func.isRequired,
  onChanged: PropTypes.func.isRequired,
};

export default PhotoAlbumActions;
