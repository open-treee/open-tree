import { useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import DocumentPreview from './DocumentPreview';
import { opensInBrowser } from './documentFile';
import { useRequest } from './useRequest';

const previewLength = 600;
const previewLines = 10;
const dateFormat = { year: 'numeric', month: 'long', day: 'numeric' };

const players = { video: 'video', audio: 'audio' };

const isLong = (text) => text.length > previewLength || text.split('\n').length > previewLines;

function MediaItemCard({ item, path, onEdit, onDeleted }) {
  const [canPlay, setCanPlay] = useState(true);
  const [isExpanded, setIsExpanded] = useState(false);
  const { isSaving, error, send } = useRequest();
  const Player = players[item.kind];
  const isDocument = item.kind === 'document';
  const heading = item.file_url ? item.name : item.title;
  const hasMore = Boolean(item.body) && isLong(item.body);

  const remove = () => {
    if (!window.confirm(`Delete “${item.name}” permanently? This cannot be undone.`)) return;
    send(async () => {
      await axios.delete(`${path}/${item.id}`);
      onDeleted(item.id);
    });
  };

  return (
    <li className="media-card" data-kind={item.kind}>
      {Player && canPlay && (
        <Player src={item.file_url} controls preload="metadata" aria-label={item.name} onError={() => setCanPlay(false)} />
      )}
      {Player && !canPlay && (
        <p className="media-card-unplayable" role="alert">This browser cannot play the file. Download it to open in another app.</p>
      )}
      {isDocument && <DocumentPreview item={item} />}
      <div className="media-card-text">
        {heading && <h3>{heading}</h3>}
        {item.body && <p className="media-card-body" data-clamped={hasMore && !isExpanded}>{item.body}</p>}
        {hasMore && (
          <button type="button" className="photo-panel-link" aria-expanded={isExpanded} onClick={() => setIsExpanded(!isExpanded)}>
            {isExpanded ? 'Show less' : 'Show all'}
          </button>
        )}
      </div>
      <div className="media-card-actions">
        <small>Added {new Date(item.created_at).toLocaleDateString(undefined, dateFormat)}</small>
        <button type="button" className="photo-panel-link" disabled={isSaving} onClick={() => onEdit(item)}>Edit</button>
        {isDocument && opensInBrowser(item) && (
          <a className="photo-panel-link" href={item.file_url} target="_blank" rel="noreferrer">Open</a>
        )}
        {item.download_url && <a className="photo-panel-link" href={item.download_url}>Download</a>}
        <button type="button" className="photo-panel-link" disabled={isSaving} onClick={remove}>Delete</button>
      </div>
      {error && <p className="import-modal-error" role="alert">{error}</p>}
    </li>
  );
}

MediaItemCard.propTypes = {
  item: PropTypes.shape({
    id: PropTypes.number.isRequired,
    kind: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    title: PropTypes.string,
    body: PropTypes.string,
    file_url: PropTypes.string,
    download_url: PropTypes.string,
    filename: PropTypes.string,
    content_type: PropTypes.string,
    file_size: PropTypes.string,
    created_at: PropTypes.string.isRequired,
  }).isRequired,
  path: PropTypes.string.isRequired,
  onEdit: PropTypes.func.isRequired,
  onDeleted: PropTypes.func.isRequired,
};

export default MediaItemCard;
