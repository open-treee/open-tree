import { useCallback, useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import { addedOn } from './addedOn';
import axios from './axiosConfig';
import CopyLinkButton from './CopyLinkButton';
import DocumentModal from './DocumentModal';
import DocumentOwner from './DocumentOwner';
import DocumentPreview from './DocumentPreview';
import { isPhoto, isReadable, opensInBrowser } from './documentFile';
import { documentGroupPath, documentPagePath, documentsPagePath } from './familyTreeSelection';
import Icon from './Icon';
import { documentsPath } from './useDocuments';
import { useRequest } from './useRequest';
import './PersonPage.css';
import './PersonMedia.css';
import './Documents.css';

const NOT_FOUND = 404;

function DocumentPage({ documentId }) {
  const [item, setItem] = useState(null);
  const [loadError, setLoadError] = useState('');
  const [isEditing, setIsEditing] = useState(false);
  const { isSaving, error, send } = useRequest();
  const itemPath = `${documentsPath}/${documentId}`;

  const load = useCallback(async (signal) => {
    try {
      const { data } = await axios.get(itemPath, { signal });
      setItem(data);
      setLoadError('');
      document.title = data.name;
    } catch (failure) {
      if (signal?.aborted) return;
      const isMissing = failure.response?.status === NOT_FOUND;
      if (isMissing) setItem(null);
      setLoadError(isMissing ? 'There is no such document.' : 'Could not load the document. Refresh the page.');
    }
  }, [itemPath]);

  useEffect(() => {
    const controller = new AbortController();
    load(controller.signal);
    return () => controller.abort();
  }, [load]);

  const remove = () => {
    if (!window.confirm(`Delete “${item.name}” permanently? This cannot be undone.`)) return;
    send(async () => {
      await axios.delete(itemPath);
      window.location.replace(item.group ? documentGroupPath(item.group.id) : documentsPagePath);
    });
  };

  return (
    <div className="person-page">
      <nav className="person-page-bar">
        <a href={documentsPagePath}><Icon name="back" />Documents</a>
      </nav>
      {loadError && !item && <p className="person-page-message" role="alert">{loadError}</p>}
      {!loadError && !item && <p className="person-page-message" role="status">Loading…</p>}
      {item && (
        <main className="documents-page">
          <article className="person-page-card document-page">
            <h1>{item.name}</h1>
            <p className="document-page-file">{[item.filename, item.file_size, addedOn(item)].join(' · ')}</p>
            <DocumentOwner owner={item.owner} />
            {item.group && (
              <a className="document-card-owner" href={documentGroupPath(item.group.id)}><Icon name="folder" />{item.group.title}</a>
            )}
            {item.description && <p className="media-card-body">{item.description}</p>}
            <div className="person-photo-actions">
              <CopyLinkButton path={documentPagePath(item.id)} className="import-modal-primary" />
              {opensInBrowser(item) && (
                <a className="import-modal-secondary" href={item.file_url} target="_blank" rel="noreferrer">Open</a>
              )}
              <a className="import-modal-secondary" href={item.download_url}>Download</a>
              <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={() => setIsEditing(true)}>Edit</button>
              <button type="button" className="person-photo-delete" disabled={isSaving} onClick={remove}>Delete</button>
            </div>
            {(error || loadError) && <p className="import-modal-error" role="alert">{error || loadError}</p>}
            {isReadable(item) ? <iframe title={item.name} src={`${itemPath}/file`} /> : <DocumentPreview item={item} />}
            {!isPhoto(item) && !isReadable(item) && <p className="person-action-note">This type of file cannot be shown here. Download it to read it.</p>}
          </article>
          {isEditing && <DocumentModal item={item} onSaved={() => load()} onClose={() => setIsEditing(false)} />}
        </main>
      )}
    </div>
  );
}

DocumentPage.propTypes = {
  documentId: PropTypes.string.isRequired,
};

export default DocumentPage;
