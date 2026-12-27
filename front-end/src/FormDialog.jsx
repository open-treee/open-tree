import { useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { useRequest } from './useRequest';

function FormDialog({ title, className = '', path, item, hasUpload = false, canSave = true, onSaved, onClose, children }) {
  const dialogRef = useRef(null);
  const titleId = useId();
  const [progress, setProgress] = useState(0);
  const { isSaving, error, send } = useRequest();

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
      await onSaved(data);
      onClose();
    });
  };

  return (
    <dialog
      className={`import-modal ${className}`.trim()}
      ref={dialogRef}
      aria-labelledby={titleId}
      onKeyDown={(event) => {
        if (event.key === 'Escape') event.stopPropagation();
      }}
      onCancel={(event) => {
        if (event.target !== dialogRef.current) return;
        event.preventDefault();
        if (!isSaving) onClose();
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>{title}</h3>
        <button type="button" className="import-modal-close" aria-label="Close" disabled={isSaving} onClick={onClose}>✕</button>
      </div>
      <form className="import-modal-form" onSubmit={save} aria-busy={isSaving}>
        {children(isSaving)}
        {isSaving && hasUpload && <progress value={progress} aria-label="Upload progress" />}
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        <div className="import-modal-actions">
          <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={onClose}>Cancel</button>
          <button type="submit" className="import-modal-primary" disabled={isSaving || !canSave}>
            {isSaving ? 'Saving…' : 'Save'}
          </button>
        </div>
      </form>
    </dialog>
  );
}

FormDialog.propTypes = {
  title: PropTypes.string.isRequired,
  className: PropTypes.string,
  path: PropTypes.string.isRequired,
  item: PropTypes.shape({ id: PropTypes.number.isRequired }),
  hasUpload: PropTypes.bool,
  canSave: PropTypes.bool,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
  children: PropTypes.func.isRequired,
};

export default FormDialog;
