import { useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import { folderName } from './fileEntries';
import FilePicker from './FilePicker';
import { postPhotoForm } from './photoRequests';
import { usePhotoUpload } from './usePhotoUpload';

const facebookHosts = new Set(['facebook.com', 'www.facebook.com', 'm.facebook.com', 'web.facebook.com']);

function facebookAlbumUrl(value) {
  try {
    const url = new URL(value);
    const albumId = url.searchParams.get('set');
    if (url.protocol === 'https:' && !url.port && !url.username && !url.password &&
        facebookHosts.has(url.hostname) && /^\/media\/set\/?$/.test(url.pathname) && /^a\.\d+$/.test(albumId)) {
      return `https://www.facebook.com/media/set/?set=${albumId}`;
    }
  } catch {
    return null;
  }
  return null;
}

function PhotoAlbumModal({ path, onCreated, onClose }) {
  const dialogRef = useRef(null);
  const titleId = useId();
  const upload = usePhotoUpload();
  const [album, setAlbum] = useState(null);
  const [typedTitle, setTypedTitle] = useState(null);
  const [isSaving, setIsSaving] = useState(false);
  const [facebookLink, setFacebookLink] = useState('');
  const [error, setError] = useState('');
  const title = album?.title ?? typedTitle ?? folderName(upload.accepted) ?? '';
  const submitLabel = album ? 'Upload the rest' : 'Create album';
  const albumUrl = facebookAlbumUrl(facebookLink.trim());

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  const close = () => (album ? onCreated() : onClose());

  const createAlbum = async (event) => {
    event.preventDefault();
    setIsSaving(true);
    setError('');
    try {
      const saved = album || await postPhotoForm(path, { title });
      setAlbum(saved);
      if (await upload.upload(`${path}/${saved.id}/photos`)) onCreated();
    } catch (requestError) {
      setError(requestError.response?.data?.error || 'Could not create the album. Try again.');
    } finally {
      setIsSaving(false);
    }
  };

  return (
    <dialog
      className="import-modal"
      ref={dialogRef}
      aria-labelledby={titleId}
      {...upload.dropTarget}
      onKeyDown={(event) => {
        if (event.key === 'Escape') event.stopPropagation();
      }}
      onCancel={(event) => {
        event.preventDefault();
        if (!isSaving) close();
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>Add album</h3>
        <button type="button" className="import-modal-close" aria-label="Close" disabled={isSaving} onClick={close}>✕</button>
      </div>
      <form className="import-modal-form" onSubmit={createAlbum} aria-busy={isSaving}>
        <FilePicker upload={upload} />
        <label>
          Album title
          <input
            name="title"
            value={title}
            required
            disabled={isSaving || Boolean(album)}
            onChange={(event) => setTypedTitle(event.target.value)}
          />
        </label>
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        <div className="import-modal-actions">
          {album && !isSaving && <button type="button" className="import-modal-secondary" onClick={close}>Done</button>}
          <button type="submit" className="import-modal-primary" disabled={isSaving || (album && !upload.accepted.length)}>
            {isSaving ? 'Saving…' : submitLabel}
          </button>
        </div>
      </form>
      <div className="import-modal-form">
        <label>
          Or paste a Facebook album link
          <input type="url" value={facebookLink} onChange={(event) => setFacebookLink(event.target.value)} />
        </label>
        <p className="import-modal-subtitle">Use the Open Tree extension on Facebook to save the album’s photos and comments to a person.</p>
        {facebookLink && !albumUrl && <p className="import-modal-error">Enter a Facebook album link.</p>}
        {albumUrl && (
          <div className="import-modal-actions">
            <a className="import-modal-secondary" href={albumUrl} target="_blank" rel="noreferrer">
              Open Facebook album
            </a>
          </div>
        )}
      </div>
    </dialog>
  );
}

PhotoAlbumModal.propTypes = {
  path: PropTypes.string.isRequired,
  onCreated: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default PhotoAlbumModal;
