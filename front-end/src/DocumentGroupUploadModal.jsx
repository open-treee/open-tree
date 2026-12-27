import { useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import DocumentGroupFields from './DocumentGroupFields';
import { documentFiles } from './documentFile';
import { folderName } from './fileEntries';
import FilePicker from './FilePicker';
import FormDialog from './FormDialog';
import { documentGroupsPath } from './useDocuments';
import { useFileUpload } from './useFileUpload';

function DocumentGroupUploadModal({ group: existingGroup = null, owner, onSaved, onClose }) {
  const upload = useFileUpload(documentFiles);
  const [group, setGroup] = useState(existingGroup);
  const [hasOwner, setHasOwner] = useState(true);

  const save = async (form) => {
    const savedGroup = group || (await axios.post(documentGroupsPath, form)).data;
    setGroup(savedGroup);
    const isComplete = await upload.upload(`${documentGroupsPath}/${savedGroup.id}/documents`);
    await onSaved();
    if (isComplete) onClose();
  };

  return (
    <FormDialog
      title={group ? `Add documents to “${group.title}”` : 'Add group of documents'}
      submitLabel={group ? 'Upload' : 'Create group'}
      closeLabel={group === existingGroup ? 'Cancel' : 'Done'}
      canSave={group ? upload.accepted.length > 0 : hasOwner}
      dropTarget={upload.dropTarget}
      onSubmit={save}
      onClose={onClose}
    >
      {(isSaving) => (
        <>
          <FilePicker upload={upload} />
          {!group && (
            <DocumentGroupFields
              suggestedTitle={folderName(upload.accepted)}
              owner={owner}
              isSaving={isSaving}
              onReadyChange={setHasOwner}
            />
          )}
        </>
      )}
    </FormDialog>
  );
}

DocumentGroupUploadModal.propTypes = {
  group: PropTypes.shape({ id: PropTypes.number.isRequired, title: PropTypes.string.isRequired }),
  owner: PropTypes.object,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default DocumentGroupUploadModal;
