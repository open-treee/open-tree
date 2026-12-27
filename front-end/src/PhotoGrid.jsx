import { useState } from 'react';
import PropTypes from 'prop-types';
import Icon from './Icon';
import { photoCount } from './photoFiles';
import { deletePhotoResource } from './photoRequests';
import { useRequest } from './useRequest';

const previewSize = 12;

function PhotoGrid({ photos, path, onOpen, onDeleted }) {
  const [showsAll, setShowsAll] = useState(false);
  const [selectedIds, setSelectedIds] = useState(null);
  const { isSaving, error, send } = useRequest();
  const isSelecting = Boolean(selectedIds);
  const visible = showsAll ? photos : photos.slice(0, previewSize);
  const selected = photos.filter(({ id }) => selectedIds?.has(id));

  const toggle = (photoId) => setSelectedIds((current) => {
    const changed = new Set(current);
    if (!changed.delete(photoId)) changed.add(photoId);
    return changed;
  });

  const selectAll = () => {
    setShowsAll(true);
    setSelectedIds(new Set(photos.map(({ id }) => id)));
  };

  const deleteSelected = () => {
    if (!window.confirm(`Delete ${photoCount(selected.length)} together with all comments and likes? This cannot be undone.`)) return;
    send(async () => {
      for (const { id } of selected) {
        await deletePhotoResource(`${path}/${id}`);
        onDeleted(id);
      }
      setSelectedIds(null);
    });
  };

  return (
    <>
      {path && photos.length > 0 && (
        <div className="photo-grid-bar">
          {isSelecting ? (
            <>
              <span role="status">{photoCount(selected.length)} selected</span>
              <button type="button" className="photo-panel-link" disabled={isSaving} onClick={selectAll}>Select all</button>
              <button type="button" className="photo-panel-link" disabled={isSaving} onClick={() => setSelectedIds(null)}>Cancel</button>
              <button type="button" className="person-photo-delete" disabled={isSaving || !selected.length} onClick={deleteSelected}>
                {isSaving ? 'Deleting…' : 'Delete selected'}
              </button>
            </>
          ) : (
            <button type="button" className="photo-panel-link" onClick={() => setSelectedIds(new Set())}>Select photos</button>
          )}
        </div>
      )}
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      <ul className="photo-grid">
        {visible.map((photo) => (
          <li key={photo.id}>
            <button
              type="button"
              className="photo-thumb"
              aria-pressed={isSelecting ? selectedIds.has(photo.id) : undefined}
              disabled={isSaving}
              onClick={() => (isSelecting ? toggle(photo.id) : onOpen(photo.id))}
            >
              <img src={photo.image_url} alt={photo.description || photo.filename || 'Photo'} loading="lazy" />
              {isSelecting && <span className="photo-thumb-check">{selectedIds.has(photo.id) && <Icon name="check" />}</span>}
              {(photo.back_url || photo.tags.length + photo.comments.length + photo.likes_count > 0) && (
                <span className="photo-thumb-counts">
                  {photo.back_url && <span title="Has a back side"><Icon name="flip" /></span>}
                  {photo.tags.length > 0 && <span title="People on the photo"><Icon name="person" />{photo.tags.length}</span>}
                  {photo.comments.length > 0 && <span title="Comments"><Icon name="comment" />{photo.comments.length}</span>}
                  {photo.likes_count > 0 && <span title="Likes"><Icon name="like" />{photo.likes_count}</span>}
                </span>
              )}
            </button>
          </li>
        ))}
      </ul>
      {photos.length > visible.length && (
        <button type="button" className="import-modal-secondary photo-grid-more" onClick={() => setShowsAll(true)}>
          Show all {photos.length} photos
        </button>
      )}
    </>
  );
}

PhotoGrid.propTypes = {
  photos: PropTypes.arrayOf(PropTypes.object).isRequired,
  path: PropTypes.string,
  onOpen: PropTypes.func.isRequired,
  onDeleted: PropTypes.func.isRequired,
};

export default PhotoGrid;
