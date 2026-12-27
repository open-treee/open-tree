import { useState } from 'react';
import PropTypes from 'prop-types';
import DocumentOwnerFields from './DocumentOwnerFields';
import { documentFormats, documentTypes } from './documentFile';
import RecordDialog from './RecordDialog';
import { documentsPath } from './useDocuments';

const descriptionRows = 3;

function DocumentModal({ item, owner, onSaved, onClose }) {
  const [hasOwner, setHasOwner] = useState(true);

  return (
    <RecordDialog
      title={item ? 'Edit document' : 'Add document'}
      path={documentsPath}
      item={item}
      hasUpload={!item}
      canSave={hasOwner}
      onSaved={onSaved}
      onClose={onClose}
    >
      {(isSaving) => (
        <>
          {!item && (
            <label>
              File
              <input type="file" name="document[file]" accept={documentTypes} required disabled={isSaving} />
              <small>{documentFormats}</small>
            </label>
          )}
          <label>
            Title
            <input type="text" name="document[title]" defaultValue={item?.title || ''} readOnly={isSaving} />
          </label>
          <label>
            Description
            <textarea
              name="document[description]"
              rows={descriptionRows}
              defaultValue={item?.description || ''}
              readOnly={isSaving}
            />
          </label>
          {!item?.group && (
            <DocumentOwnerFields initialOwner={item ? item.owner : owner} isSaving={isSaving} onReadyChange={setHasOwner} />
          )}
        </>
      )}
    </RecordDialog>
  );
}

DocumentModal.propTypes = {
  item: PropTypes.shape({
    id: PropTypes.string.isRequired,
    title: PropTypes.string,
    description: PropTypes.string,
    group: PropTypes.object,
    owner: PropTypes.object,
  }),
  owner: PropTypes.object,
  onSaved: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default DocumentModal;
