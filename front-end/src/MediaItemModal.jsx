import { useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { useRequest } from './useRequest';

const descriptionRows = 3;
const textRows = 14;

function MediaItemModal({ mediaKind, item, path, onSaved, onClose }) {
  const dialogRef = useRef(null);
  const titleId = useId();
  const [progress, setProgress] = useState(0);
  const { isSaving, error, send } = useRequest();
  const { kind, noun, accept, formats, bodyLabel } = mediaKind;
  const isWritten = !accept;
  const needsFile = !isWritten && !item;

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  const save = (event) => {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    setProgress(0);
    send(async () => {
      const { data } = item
        ? await axios.patch(`${path}/${item.id}`, form)
        : await axios.post(path, form, { onUploadProgress: (upload) => setProgress(upload.progress ?? 0) });
      onSaved(data);
      onClose();
    });
  };

  return (
    <dialog
      className={`import-modal ${isWritten ? 'media-text-modal' : ''}`}
      ref={dialogRef}
      aria-labelledby={titleId}
      onKeyDown={(event) => {
        if (event.key === 'Escape') event.stopPropagation();
      }}
      onCancel={(event) => {
        event.preventDefault();
        if (!isSaving) onClose();
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>{item ? 'Edit' : 'Add'} {noun}</h3>
        <button type="button" className="import-modal-close" aria-label="Close" disabled={isSaving} onClick={onClose}>✕</button>
      </div>
      <form className="import-modal-form" onSubmit={save} aria-busy={isSaving}>
        {!item && <input type="hidden" name="media_item[kind]" value={kind} />}
        {needsFile && (
          <label>
            File
            <input type="file" name="media_item[file]" accept={accept} required disabled={isSaving} />
            <small>{formats}</small>
          </label>
        )}
        <label>
          Title
          <input type="text" name="media_item[title]" defaultValue={item?.title || ''} readOnly={isSaving} />
        </label>
        <label>
          {bodyLabel}
          <textarea
            name="media_item[body]"
            rows={isWritten ? textRows : descriptionRows}
            defaultValue={item?.body || ''}
            required={isWritten}
            readOnly={isSaving}
          />
        </label>
        {isSaving && needsFile && <progress value={progress} aria-label="Upload progress" />}
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        <div className="import-modal-actions">
          <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={onClose}>Cancel</button>
          <button type="submit" className="import-modal-primary" disabled={isSaving}>
            {isSaving ? 'Saving…' : 'Save'}
          </button>
        </div>
      </form>
    </dialog>
  );
}

MediaItemModal.propTypes = {
  mediaKind: PropTypes.shape({
    kind: PropTypes.string.isRequired,
    noun: PropTypes.string.isRequired,
    accept: PropTypes.string,
    formats: PropTypes.string,
    bodyLabel: PropTypes.string.isRequired,
  }).isRequired,
  item: PropTypes.shape({ id: PropTypes.number.isRequired, title: PropTypes.string, body: PropTypes.string }),
  path: PropTypes.string.isRequired,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default MediaItemModal;
