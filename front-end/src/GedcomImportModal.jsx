import { useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { useDismissOnOutsideClick } from './useDismissOnOutsideClick';

// Uploads a GEDCOM file; the server answers with the new tree's root couple.
function GedcomImportModal({ onClose, onImported }) {
  const modalRef = useRef(null);
  const [file, setFile] = useState(null);
  const [isImporting, setIsImporting] = useState(false);
  const [error, setError] = useState('');

  useDismissOnOutsideClick(!isImporting, modalRef, onClose);

  const importFile = async (event) => {
    event.preventDefault();
    setError('');
    if (!file) {
      setError('Select a GEDCOM file to import.');
      return;
    }

    const formData = new FormData();
    formData.append('file', file);
    try {
      setIsImporting(true);
      const { data } = await axios.post('/api/gedcom/import', formData);
      await onImported(data?.root_id ? String(data.root_id) : null);
    } catch (importError) {
      setError(importError.response?.data?.error || 'Failed to import the GEDCOM file.');
      setIsImporting(false);
    }
  };

  return (
    <div className="import-modal-overlay" role="dialog" aria-modal="true" aria-label="Import GEDCOM file">
      <div className="import-modal" ref={modalRef}>
        <div className="import-modal-header">
          <h3>Import GEDCOM file</h3>
          <button type="button" onClick={onClose} className="import-modal-close" aria-label="Close" disabled={isImporting}>
            ✕
          </button>
        </div>
        <p className="import-modal-subtitle">Upload a GEDCOM file to create a new family tree.</p>
        <form className="import-modal-form" onSubmit={importFile}>
          <label>
            GEDCOM file
            <input
              type="file"
              accept=".ged,.gedcom,text/plain"
              disabled={isImporting}
              onChange={(event) => setFile(event.target.files?.[0] || null)}
            />
          </label>
          {error && <p className="import-modal-error" role="alert">{error}</p>}
          <div className="import-modal-actions">
            <button type="button" className="import-modal-secondary" onClick={onClose} disabled={isImporting}>
              Cancel
            </button>
            <button type="submit" className="import-modal-primary" disabled={isImporting}>
              {isImporting ? 'Importing...' : 'Import GEDCOM'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

GedcomImportModal.propTypes = {
  onClose: PropTypes.func.isRequired,
  onImported: PropTypes.func.isRequired,
};

export default GedcomImportModal;
