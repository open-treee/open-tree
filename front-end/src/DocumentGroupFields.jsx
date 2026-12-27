import { useState } from 'react';
import PropTypes from 'prop-types';
import DocumentOwnerFields from './DocumentOwnerFields';

const descriptionRows = 3;

function DocumentGroupFields({ group, suggestedTitle = '', owner, isSaving, onReadyChange }) {
  const [typedTitle, setTypedTitle] = useState(group?.title ?? null);

  return (
    <>
      <label>
        Group title
        <input
          type="text"
          name="document_group[title]"
          value={typedTitle ?? suggestedTitle}
          required
          readOnly={isSaving}
          onChange={(event) => setTypedTitle(event.target.value)}
        />
      </label>
      <label>
        Description
        <textarea
          name="document_group[description]"
          rows={descriptionRows}
          defaultValue={group?.description || ''}
          readOnly={isSaving}
        />
      </label>
      <DocumentOwnerFields
        record="document_group"
        legend="Whose documents are these?"
        initialOwner={group ? group.owner : owner}
        isSaving={isSaving}
        onReadyChange={onReadyChange}
      />
    </>
  );
}

DocumentGroupFields.propTypes = {
  group: PropTypes.shape({ title: PropTypes.string.isRequired, description: PropTypes.string, owner: PropTypes.object }),
  suggestedTitle: PropTypes.string,
  owner: PropTypes.object,
  isSaving: PropTypes.bool.isRequired,
  onReadyChange: PropTypes.func.isRequired,
};

export default DocumentGroupFields;
