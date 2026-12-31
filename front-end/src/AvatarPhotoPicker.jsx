import { useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import ModalDialog from './ModalDialog';
import { loadPhotoGroups } from './photoGroups';
import PhotoGrid from './PhotoGrid';
import './AvatarPhotoPicker.css';

function AvatarPhotoPicker({ personId, onChoose, onClose }) {
  const inputRef = useRef(null);
  const [groups, setGroups] = useState(null);
  const [error, setError] = useState('');
  const filledGroups = groups?.filter(({ photos }) => photos.length);

  useEffect(() => {
    const controller = new AbortController();
    loadPhotoGroups(`/api/people/${personId}`, { signal: controller.signal }).then(setGroups).catch(() => {
      if (!controller.signal.aborted) setError('Could not load the photos. You can still choose a file.');
    });
    return () => controller.abort();
  }, [personId]);

  const chooseFile = ({ target }) => {
    const [file] = target.files;
    target.value = '';
    if (file) onChoose({ source: file });
  };

  const choosePhoto = (photos, photoId) => {
    const photo = photos.find(({ id }) => id === photoId);
    onChoose({ source: photo.image_url, face: photo.tags.find(({ person }) => person?.id === personId) });
  };

  return (
    <ModalDialog title="Choose a photo" className="avatar-photo-picker" onClose={onClose}>
      <div className="file-picker">
        <button type="button" className="import-modal-primary" onClick={() => inputRef.current.click()}>
          Choose from this computer
        </button>
        <input ref={inputRef} type="file" accept="image/*" aria-label="Photo from this computer" hidden onChange={chooseFile} />
        <small>You can also paste a copied image.</small>
      </div>
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {!error && !groups && <p className="import-modal-subtitle" role="status">Loading photos…</p>}
      {filledGroups?.length === 0 && <p className="import-modal-subtitle">No photos of this person in the tree yet.</p>}
      {filledGroups?.map(({ key, title, photos }) => (
        <section key={key} aria-label={title}>
          <h4>{title} <span>{photos.length}</span></h4>
          <PhotoGrid photos={photos} onOpen={(photoId) => choosePhoto(photos, photoId)} />
        </section>
      ))}
    </ModalDialog>
  );
}

AvatarPhotoPicker.propTypes = {
  personId: PropTypes.string.isRequired,
  onChoose: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default AvatarPhotoPicker;
