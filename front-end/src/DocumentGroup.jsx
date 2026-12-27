import { useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import DocumentCard from './DocumentCard';
import DocumentOwner from './DocumentOwner';
import { documentCount } from './documentFile';
import { documentsByFolder } from './documentLibrary';
import Icon from './Icon';
import { documentGroupsPath } from './useDocuments';
import { useRequest } from './useRequest';

const scrollTo = (element) => element?.scrollIntoView({ block: 'center' });

function DocumentGroup({ group, isHighlighted, showsOwner, onAddDocuments, onEdit, onEditDocument, onChanged }) {
  const [isDeleting, setIsDeleting] = useState(false);
  const { isSaving, error, send } = useRequest();
  const size = group.documents.length;
  const folders = documentsByFolder(group.documents);

  const remove = (params) => send(async () => {
    await axios.delete(`${documentGroupsPath}/${group.id}`, { params });
    await onChanged();
  });

  return (
    <details
      className="document-group"
      ref={isHighlighted ? scrollTo : undefined}
      open={isHighlighted}
      aria-current={isHighlighted || undefined}
    >
      <summary>
        <Icon name="folder" />
        <strong>{group.title}</strong>
        <small>{documentCount(size)}</small>
      </summary>
      {showsOwner && <DocumentOwner owner={group.owner} />}
      {group.description && <p className="media-card-body">{group.description}</p>}
      <div className="person-photo-actions">
        <button type="button" className="import-modal-secondary" onClick={onAddDocuments}>Add documents</button>
        <button type="button" className="import-modal-secondary" onClick={onEdit}>Edit group</button>
        <button type="button" className="import-modal-secondary" aria-expanded={isDeleting} onClick={() => setIsDeleting(!isDeleting)}>
          Delete group
        </button>
      </div>
      {isDeleting && (
        <div className="photo-album-form" role="group" aria-label={`Delete ${group.title}`}>
          <p>
            Delete the group “{group.title}”?
            {size > 0 && ' You can keep its documents outside the group. Documents deleted with it cannot be restored.'}
          </p>
          <div className="person-photo-actions">
            <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={() => remove()}>
              {size ? 'Delete group, keep documents' : 'Delete group'}
            </button>
            {size > 0 && (
              <button type="button" className="person-photo-delete" disabled={isSaving} onClick={() => remove({ with_documents: true })}>
                Delete group and {documentCount(size)}
              </button>
            )}
            <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={() => setIsDeleting(false)}>Cancel</button>
          </div>
        </div>
      )}
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {folders.map(({ folder, items }) => (
        <section key={folder}>
          {folders.length > 1 && <h4>{folder || 'No folder'}</h4>}
          <ul className="media-list">
            {items.map((item) => (
              <DocumentCard
                key={item.id}
                item={item}
                onEdit={() => onEditDocument(item)}
                onDeleted={onChanged}
              />
            ))}
          </ul>
        </section>
      ))}
    </details>
  );
}

DocumentGroup.propTypes = {
  group: PropTypes.shape({
    id: PropTypes.number.isRequired,
    title: PropTypes.string.isRequired,
    description: PropTypes.string,
    owner: PropTypes.object,
    documents: PropTypes.arrayOf(PropTypes.shape({ id: PropTypes.string.isRequired, folder: PropTypes.string })).isRequired,
  }).isRequired,
  isHighlighted: PropTypes.bool.isRequired,
  showsOwner: PropTypes.bool.isRequired,
  onAddDocuments: PropTypes.func.isRequired,
  onEdit: PropTypes.func.isRequired,
  onEditDocument: PropTypes.func.isRequired,
  onChanged: PropTypes.func.isRequired,
};

export default DocumentGroup;
