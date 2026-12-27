import { useState } from 'react';
import PropTypes from 'prop-types';
import DocumentGroupFields from './DocumentGroupFields';
import RecordDialog from './RecordDialog';
import { documentGroupsPath } from './useDocuments';

function DocumentGroupModal({ group, onSaved, onClose }) {
  const [hasOwner, setHasOwner] = useState(true);

  return (
    <RecordDialog
      title="Edit group"
      path={documentGroupsPath}
      item={group}
      canSave={hasOwner}
      onSaved={onSaved}
      onClose={onClose}
    >
      {(isSaving) => <DocumentGroupFields group={group} isSaving={isSaving} onReadyChange={setHasOwner} />}
    </RecordDialog>
  );
}

DocumentGroupModal.propTypes = {
  group: PropTypes.shape({ id: PropTypes.number.isRequired }).isRequired,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default DocumentGroupModal;
