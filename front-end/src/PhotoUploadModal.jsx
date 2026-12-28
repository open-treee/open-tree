import { useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import FilePicker from './FilePicker';
import { postPhotoForm } from './photoRequests';
import { usePhotoUpload } from './usePhotoUpload';

function PhotoUploadModal({ onClose, onUploaded, path }) {
  const dialogRef = useRef(null);
  const titleId = useId();
  const upload = usePhotoUpload();
  const [isImporting, setIsImporting] = useState(false);
  const [isImported, setIsImported] = useState(false);
  const [facebookUrl, setFacebookUrl] = useState('');
  const [error, setError] = useState('');
  const isBusy = isImporting || upload.isUploading;
  const hasFacebookUrl = Boolean(facebookUrl.trim());
  const hasAdded = isImported || upload.result.added + upload.result.repeated > 0;
  const idleLabel = hasFacebookUrl && !upload.accepted.length ? 'Import photo' : 'Upload';
  const submitLabel = isBusy ? 'Uploading…' : idleLabel;

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  const close = () => {
    dialogRef.current.close();
    onClose();
  };

  const importFromFacebook = async (url) => {
    if (isBusy) return;

    setIsImporting(true);
    setIsImported(false);
    setError('');
    try {
      await postPhotoForm(path, { facebook_url: url });
      setFacebookUrl('');
      setIsImported(true);
      onUploaded();
    } catch (importError) {
      setError(importError.response?.data?.error || 'Could not import the photo. Try again.');
    } finally {
      setIsImporting(false);
    }
  };

  const save = async (event) => {
    event.preventDefault();
    if (hasFacebookUrl) await importFromFacebook(facebookUrl.trim());
    if (!upload.accepted.length) return;

    await upload.upload(path);
    onUploaded();
  };

  const pasteFacebookUrl = (event) => {
    const url = event.clipboardData.getData('text/plain').trim();
    if (!url) return;

    event.preventDefault();
    setFacebookUrl(url);
    importFromFacebook(url);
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
        if (!isBusy) close();
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>Add photos</h3>
        <button type="button" className="import-modal-close" aria-label="Close" disabled={isBusy} onClick={close}>
          ✕
        </button>
      </div>
      <form className="import-modal-form" onSubmit={save} aria-busy={isBusy}>
        <FilePicker upload={upload} />
        <label>
          Or paste a Facebook photo link
          <input
            type="url"
            value={facebookUrl}
            placeholder="https://www.facebook.com/photo/…"
            disabled={isBusy}
            onChange={(event) => {
              setFacebookUrl(event.target.value);
              setError('');
            }}
            onPaste={pasteFacebookUrl}
          />
        </label>
        {isImported && <p className="import-modal-subtitle" role="status">Facebook photo added.</p>}
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        <div className="import-modal-actions">
          <button type="button" className="import-modal-secondary" disabled={isBusy} onClick={close}>
            {hasAdded ? 'Done' : 'Cancel'}
          </button>
          <button type="submit" className="import-modal-primary" disabled={isBusy || !(upload.accepted.length || hasFacebookUrl)}>
            {submitLabel}
          </button>
        </div>
      </form>
    </dialog>
  );
}

PhotoUploadModal.propTypes = {
  onClose: PropTypes.func.isRequired,
  onUploaded: PropTypes.func.isRequired,
  path: PropTypes.string.isRequired,
};

export default PhotoUploadModal;
