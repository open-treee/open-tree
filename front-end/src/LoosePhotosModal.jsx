import { useEffect, useId, useRef } from 'react';
import PropTypes from 'prop-types';
import PersonPhotos from './PersonPhotos';

function LoosePhotosModal({ onClose }) {
  const dialogRef = useRef(null);
  const titleId = useId();

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  return (
    <dialog
      className="import-modal"
      ref={dialogRef}
      aria-labelledby={titleId}
      onCancel={(event) => {
        event.preventDefault();
        onClose();
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>Photos without a person</h3>
        <button type="button" className="import-modal-close" aria-label="Close" onClick={onClose}>✕</button>
      </div>
      <PersonPhotos basePath="/api" canAssign startExpanded />
    </dialog>
  );
}

LoosePhotosModal.propTypes = {
  onClose: PropTypes.func.isRequired,
};

export default LoosePhotosModal;
