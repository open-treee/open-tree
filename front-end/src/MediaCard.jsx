import { useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { useRequest } from './useRequest';

const previewLength = 600;
const previewLines = 10;
const dateFormat = { year: 'numeric', month: 'long', day: 'numeric' };

const isLong = (text) => text.length > previewLength || text.split('\n').length > previewLines;

function MediaCard({ item, heading, text, path, links, onEdit, onDeleted, children }) {
  const [isExpanded, setIsExpanded] = useState(false);
  const { isSaving, error, send } = useRequest();
  const hasMore = Boolean(text) && isLong(text);

  const remove = () => {
    if (!window.confirm(`Delete “${item.name}” permanently? This cannot be undone.`)) return;
    send(async () => {
      await axios.delete(`${path}/${item.id}`);
      await onDeleted(item.id);
    });
  };

  return (
    <li className="media-card">
      {children}
      <div className="media-card-text">
        {heading && <h3>{heading}</h3>}
        {text && <p className="media-card-body" data-clamped={hasMore && !isExpanded}>{text}</p>}
        {hasMore && (
          <button type="button" className="photo-panel-link" aria-expanded={isExpanded} onClick={() => setIsExpanded(!isExpanded)}>
            {isExpanded ? 'Show less' : 'Show all'}
          </button>
        )}
      </div>
      <div className="media-card-actions">
        <small>Added {new Date(item.created_at).toLocaleDateString(undefined, dateFormat)}</small>
        <button type="button" className="photo-panel-link" disabled={isSaving} onClick={() => onEdit(item)}>Edit</button>
        {links}
        {item.download_url && <a className="photo-panel-link" href={item.download_url}>Download</a>}
        <button type="button" className="photo-panel-link" disabled={isSaving} onClick={remove}>Delete</button>
      </div>
      {error && <p className="import-modal-error" role="alert">{error}</p>}
    </li>
  );
}

MediaCard.propTypes = {
  item: PropTypes.shape({
    id: PropTypes.number.isRequired,
    name: PropTypes.string.isRequired,
    download_url: PropTypes.string,
    created_at: PropTypes.string.isRequired,
  }).isRequired,
  heading: PropTypes.string,
  text: PropTypes.string,
  path: PropTypes.string.isRequired,
  links: PropTypes.node,
  onEdit: PropTypes.func.isRequired,
  onDeleted: PropTypes.func.isRequired,
  children: PropTypes.node,
};

export default MediaCard;
