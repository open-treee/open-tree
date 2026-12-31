import { useId, useLayoutEffect, useRef } from 'react';
import PropTypes from 'prop-types';

function ModalDialog({ title, className = '', isBusy = false, dropTarget, onClose, children }) {
  const dialogRef = useRef(null);
  const titleId = useId();

  useLayoutEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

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
        if (!isBusy) onClose();
      }}
      onClose={() => {
        const dialog = dialogRef.current;
        if (!dialog || dialog.open) return;
        if (isBusy) dialog.showModal();
        else onClose();
      }}
    >
      <div className="import-modal-header">
        <h3 id={titleId}>{title}</h3>
        <button type="button" className="import-modal-close" aria-label="Close" disabled={isBusy} onClick={onClose}>✕</button>
      </div>
      {children}
    </dialog>
  );
}

ModalDialog.propTypes = {
  title: PropTypes.string.isRequired,
  className: PropTypes.string,
  isBusy: PropTypes.bool,
  dropTarget: PropTypes.shape({ onDragOver: PropTypes.func.isRequired, onDrop: PropTypes.func.isRequired }),
  onClose: PropTypes.func.isRequired,
  children: PropTypes.node.isRequired,
};

export default ModalDialog;
