import { useState } from 'react';
import PropTypes from 'prop-types';
import DocumentCard from './DocumentCard';
import DocumentModal from './DocumentModal';
import './PersonMedia.css';
import './Documents.css';

function Documents({ documents, error, owner = null, emptyText, onChanged }) {
  const [form, setForm] = useState(null);

  return (
    <div className="documents">
      <button type="button" className="import-modal-primary" onClick={() => setForm({ item: null })}>Add document</button>
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {!error && !documents && <p className="person-action-note" role="status">Loading…</p>}
      {documents?.length === 0 && <p className="person-action-note">{emptyText}</p>}
      {documents?.length > 0 && (
        <ul className="media-list">
          {documents.map((item) => (
            <DocumentCard
              key={item.id}
              item={item}
              showsOwner={!owner || item.owner?.id !== owner.id}
              onEdit={() => setForm({ item })}
              onDeleted={onChanged}
            />
          ))}
        </ul>
      )}
      {form && <DocumentModal item={form.item} owner={owner} onSaved={onChanged} onClose={() => setForm(null)} />}
    </div>
  );
}

Documents.propTypes = {
  documents: PropTypes.arrayOf(PropTypes.shape({ id: PropTypes.number.isRequired })),
  error: PropTypes.string.isRequired,
  owner: PropTypes.shape({ id: PropTypes.string.isRequired }),
  emptyText: PropTypes.string.isRequired,
  onChanged: PropTypes.func.isRequired,
};

export default Documents;
