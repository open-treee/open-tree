import { useEffect, useId, useRef } from 'react';
import PropTypes from 'prop-types';
import { useRequest } from './useRequest';

function FormDialog({ title, className = '', submitLabel = 'Save', closeLabel = 'Cancel', canSave = true, dropTarget, onSubmit, onClose, children }) {
  const dialogRef = useRef(null);
  const titleId = useId();
  const { isSaving, error, send } = useRequest();

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  const save = (event) => {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    send(() => onSubmit(form));
  };

  return (
    <dialog
      className={`import-modal ${className}`.trim()}
      ref={dialogRef}
      aria-labelledby={titleId}
      {...dropTarget}
      onKeyDown={(event) => {
        if (event.key === 'Escape') event.stopPropagation();
      }}
      onCancel={(event) => {
        if (event.target !== dialogRef.current) return;
        event.preventDefault();
        if (!isSaving) onClose();
      }}
      onClose={() => {
        const dialog = dialogRef.current;
        if (!dialog || dialog.open) return;
        if (isSaving) dialog.showModal();
        else onClose();
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>{title}</h3>
        <button type="button" className="import-modal-close" aria-label="Close" disabled={isSaving} onClick={onClose}>✕</button>
      </div>
      <form className="import-modal-form" onSubmit={save} aria-busy={isSaving}>
        {children(isSaving)}
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        <div className="import-modal-actions">
          <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={onClose}>{closeLabel}</button>
          <button type="submit" className="import-modal-primary" disabled={isSaving || !canSave}>
            {isSaving ? 'Saving…' : submitLabel}
          </button>
        </div>
      </form>
    </dialog>
  );
}

FormDialog.propTypes = {
  title: PropTypes.string.isRequired,
  className: PropTypes.string,
  submitLabel: PropTypes.string,
  closeLabel: PropTypes.string,
  canSave: PropTypes.bool,
  dropTarget: PropTypes.shape({ onDragOver: PropTypes.func.isRequired, onDrop: PropTypes.func.isRequired }),
  onSubmit: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
  children: PropTypes.func.isRequired,
};

export default FormDialog;
