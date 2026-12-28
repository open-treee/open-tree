import { useState } from 'react';
import PropTypes from 'prop-types';
import DocumentCard from './DocumentCard';
import DocumentGroup from './DocumentGroup';
import DocumentGroupModal from './DocumentGroupModal';
import DocumentGroupUploadModal from './DocumentGroupUploadModal';
import DocumentModal from './DocumentModal';
import './PersonMedia.css';
import './Documents.css';

function Documents({ library, error, owner = null, openGroupId = null, emptyText, onChanged }) {
  const [form, setForm] = useState(null);
  const Form = form?.component;
  const { documents = [], groups = [] } = library || {};
  const showsOwner = (item) => !owner || item.owner?.id !== owner.id;
  const open = (component, props) => setForm({ component, props });

  return (
    <div className="documents">
      <div className="person-photo-actions">
        <button type="button" className="import-modal-primary" onClick={() => open(DocumentModal, { owner })}>Add document</button>
        <button type="button" className="import-modal-secondary" onClick={() => open(DocumentGroupUploadModal, { owner })}>
          Add group or folder
        </button>
      </div>
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {!error && !library && <p className="person-action-note" role="status">Loading…</p>}
      {library && !documents.length && !groups.length && <p className="person-action-note">{emptyText}</p>}
      {groups.map((group) => (
        <DocumentGroup
          key={group.id}
          group={group}
          isHighlighted={group.id === openGroupId}
          showsOwner={showsOwner(group)}
          onAddDocuments={() => open(DocumentGroupUploadModal, { group })}
          onEdit={() => open(DocumentGroupModal, { group })}
          onEditDocument={(item) => open(DocumentModal, { item })}
          onChanged={onChanged}
        />
      ))}
      {documents.length > 0 && (
        <ul className="media-list">
          {documents.map((item) => (
            <DocumentCard
              key={item.id}
              item={item}
              showsOwner={showsOwner(item)}
              onEdit={() => open(DocumentModal, { item })}
              onDeleted={onChanged}
            />
          ))}
        </ul>
      )}
      {form && <Form {...form.props} onSaved={onChanged} onClose={() => setForm(null)} />}
    </div>
  );
}

const itemsOf = (idType) => PropTypes.arrayOf(PropTypes.shape({ id: idType.isRequired })).isRequired;

Documents.propTypes = {
  library: PropTypes.shape({ documents: itemsOf(PropTypes.string), groups: itemsOf(PropTypes.number) }),
  error: PropTypes.string.isRequired,
  owner: PropTypes.shape({ id: PropTypes.string.isRequired }),
  openGroupId: PropTypes.number,
  emptyText: PropTypes.string.isRequired,
  onChanged: PropTypes.func.isRequired,
};

export default Documents;
