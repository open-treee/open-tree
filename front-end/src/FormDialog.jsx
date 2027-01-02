import PropTypes from 'prop-types';
import ModalDialog from './ModalDialog';
import { useRequest } from './useRequest';

function FormDialog({ title, className, submitLabel = 'Save', closeLabel = 'Cancel', canSave = true, dropTarget, onSubmit, onClose, children }) {
  const { isSaving, error, send } = useRequest();

  const save = (event) => {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    send(() => onSubmit(form));
  };

  return (
    <ModalDialog title={title} className={className} isBusy={isSaving} dropTarget={dropTarget} onClose={onClose}>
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
    </ModalDialog>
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
