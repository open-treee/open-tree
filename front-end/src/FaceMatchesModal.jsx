import { useCallback, useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import FaceCrop from './FaceCrop';
import FaceScanStatus from './FaceScanStatus';
import Icon from './Icon';
import { photoCount } from './photoFiles';
import { postPhotoForm } from './photoRequests';
import { useRequest } from './useRequest';

function FaceMatchesModal({ tag, imageUrl, onSigned, onClose }) {
  const dialogRef = useRef(null);
  const titleId = useId();
  const [found, setFound] = useState(null);
  const [chosen, setChosen] = useState(new Set());
  const [hasLoadError, setHasLoadError] = useState(false);
  const [signedCount, setSignedCount] = useState(0);
  const { isSaving, error, send } = useRequest();
  const path = `/api/photos/${tag.photo_id}/tags/${tag.id}`;

  const load = useCallback(async () => setFound((await axios.get(`${path}/matches`)).data), [path]);

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  useEffect(() => {
    load().catch(() => setHasLoadError(true));
  }, [load]);

  const toggle = (faceId) => setChosen((current) => {
    const changed = new Set(current);
    if (!changed.delete(faceId)) changed.add(faceId);
    return changed;
  });

  const sign = () => send(async () => {
    const tags = await postPhotoForm(`${path}/matches`, { face_ids: [...chosen] });
    setSignedCount((current) => current + tags.length);
    setChosen(new Set());
    onSigned(tags);
    await load();
  });

  const reject = (faceId) => send(async () => {
    await postPhotoForm(`${path}/rejections`, { face_id: faceId });
    setChosen((current) => new Set([...current].filter((id) => id !== faceId)));
    await load();
  });

  const hasExamples = found?.examples > 0;

  return (
    <dialog
      className="import-modal face-matches"
      ref={dialogRef}
      aria-labelledby={titleId}
      onCancel={(event) => {
        event.preventDefault();
        onClose();
      }}
    >
      <div className="import-modal-header">
        <div className="face-matches-person">
          <FaceCrop url={imageUrl} frame={tag} />
          <div>
            <h3 id={titleId}>Is this {tag.name}?</h3>
            {hasExamples && <p className="import-modal-subtitle">Compared with {photoCount(found.examples)} where they are signed.</p>}
          </div>
        </div>
        <button type="button" className="import-modal-close" aria-label="Close" onClick={onClose}>✕</button>
      </div>
      <FaceScanStatus />
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {hasLoadError && <p className="import-modal-error" role="alert">Could not look for this face. Close the window and try again.</p>}
      {!found && !hasLoadError && <p className="person-action-note" role="status">Looking for this face…</p>}
      {found && !hasExamples && (
        <p className="person-action-note">
          This face is too small or was not recognized, so it cannot be compared. Sign the same person on a photo where the face is larger.
        </p>
      )}
      {signedCount > 0 && <p className="face-matches-signed" role="status">Signed on {photoCount(signedCount)}.</p>}
      {hasExamples && !found.total && <p className="person-action-note">No more similar faces on the photos read so far.</p>}
      {found?.total > 0 && (
        <>
          <p className="person-action-note">Click every photo where this is really them. The most similar faces come first.</p>
          <ul className="face-matches-list" aria-busy={isSaving}>
            {found.matches.map(({ face, photo, likely }) => (
              <li key={face.id}>
                <button
                  type="button"
                  className="face-match"
                  aria-pressed={chosen.has(face.id)}
                  disabled={isSaving}
                  onClick={() => toggle(face.id)}
                >
                  <FaceCrop url={photo.image_url} frame={face} label={photo.description || `Face from ${photo.album_title || 'a photo'}`} />
                  {chosen.has(face.id) && <span className="face-match-check"><Icon name="check" /></span>}
                </button>
                <strong>{likely ? 'Likely match' : 'Possible match'}</strong>
                {photo.album_title && <span>{photo.album_title}</span>}
                <span className="face-match-links">
                  <a className="photo-panel-link" href={photo.image_url} target="_blank" rel="noreferrer">Whole photo</a>
                  <button type="button" className="photo-panel-link" disabled={isSaving} onClick={() => reject(face.id)}>Not them</button>
                </span>
              </li>
            ))}
          </ul>
        </>
      )}
      <div className="import-modal-actions face-matches-actions">
        {found?.total > found?.matches.length && (
          <span>The {found.matches.length} closest of {found.total} similar faces are shown.</span>
        )}
        <button type="button" className="import-modal-secondary" onClick={onClose}>Done</button>
        <button type="button" className="import-modal-primary" disabled={isSaving || !chosen.size} onClick={sign}>
          {chosen.size ? `Yes, sign ${photoCount(chosen.size)}` : 'Yes, sign'}
        </button>
      </div>
    </dialog>
  );
}

FaceMatchesModal.propTypes = {
  tag: PropTypes.shape({
    id: PropTypes.number.isRequired,
    photo_id: PropTypes.number.isRequired,
    name: PropTypes.string.isRequired,
  }).isRequired,
  imageUrl: PropTypes.string.isRequired,
  onSigned: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default FaceMatchesModal;
