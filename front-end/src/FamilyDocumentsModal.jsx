import { useEffect, useId, useRef } from 'react';
import PropTypes from 'prop-types';
import Documents from './Documents';
import { familyKind, familyOwner, ownerFields } from './documentOwners';
import { useDocuments } from './useDocuments';

function FamilyDocumentsModal({ family, onClose }) {
  const dialogRef = useRef(null);
  const titleId = useId();
  const { documents, error, reload } = useDocuments(ownerFields[familyKind], family.id);

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  return (
    <dialog
      className="import-modal family-documents"
      ref={dialogRef}
      aria-labelledby={titleId}
      onCancel={(event) => {
        if (event.target !== dialogRef.current) return;
        event.preventDefault();
        onClose();
      }}
    >
      <div className="import-modal-header">
        <div>
          <h3 id={titleId}>Family documents</h3>
          <p className="import-modal-subtitle">{family.name}</p>
        </div>
        <button type="button" className="import-modal-close" aria-label="Close" onClick={onClose}>✕</button>
      </div>
      <Documents
        documents={documents}
        error={error}
        owner={familyOwner(family)}
        emptyText="No documents of this family yet. Keep marriage certificates, deeds or shared letters here."
        onChanged={reload}
      />
    </dialog>
  );
}

FamilyDocumentsModal.propTypes = {
  family: PropTypes.shape({
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    people: PropTypes.arrayOf(PropTypes.object).isRequired,
  }).isRequired,
  onClose: PropTypes.func.isRequired,
};

export default FamilyDocumentsModal;
