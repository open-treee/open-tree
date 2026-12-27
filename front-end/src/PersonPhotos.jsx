import { useEffect, useId, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import FaceScanStatus from './FaceScanStatus';
import PhotoAlbumActions from './PhotoAlbumActions';
import PhotoAlbumModal from './PhotoAlbumModal';
import PhotoGrid from './PhotoGrid';
import PhotoUploadModal from './PhotoUploadModal';
import PhotoViewer from './PhotoViewer';

function PersonPhotos({ basePath, canAssign = false, startExpanded = false, onCountChange }) {
  const galleryId = useId();
  const [isExpanded, setIsExpanded] = useState(startExpanded);
  const [uploadPath, setUploadPath] = useState(null);
  const [isAlbumModalOpen, setIsAlbumModalOpen] = useState(false);
  const [groups, setGroups] = useState(null);
  const [opened, setOpened] = useState(null);
  const [refreshGallery, setRefreshGallery] = useState(false);
  const [error, setError] = useState('');
  const photoPath = `${basePath}/photos`;
  const albumPath = `${basePath}/albums`;
  const taggedPath = canAssign ? null : `${basePath}/tagged_photos`;

  useEffect(() => {
    if (!isExpanded) return undefined;

    const controller = new AbortController();
    const load = async (path) => (await axios.get(path, { signal: controller.signal })).data;
    Promise.all([load(photoPath), load(albumPath), taggedPath ? load(taggedPath) : []])
      .then(([photos, albums, tagged]) => setGroups([
        { key: 'photos', photos, path: photoPath, canAssign },
        ...albums.map((album) => ({ ...album, key: `album-${album.id}`, albumId: album.id, path: `${albumPath}/${album.id}/photos` })),
        { key: 'tagged', title: 'Also appears in', photos: tagged },
      ]))
      .catch(() => {
        if (!controller.signal.aborted) setError('Could not load photos. Try opening the gallery again.');
      });
    return () => controller.abort();
  }, [isExpanded, refreshGallery, photoPath, albumPath, taggedPath, canAssign]);

  useEffect(() => {
    if (groups) onCountChange?.(groups.flatMap(({ photos }) => photos).length);
  }, [groups, onCountChange]);

  const reloadGallery = () => {
    setError('');
    setRefreshGallery((current) => !current);
    setIsExpanded(true);
  };

  const updatePhotos = (change) => setGroups((current) => current.map((group) => ({
    ...group, photos: group.photos.flatMap((photo) => change(photo)),
  })));

  const updatePhoto = (photoId, change) => updatePhotos((photo) => (photo.id === photoId ? change(photo) : photo));

  const updateAuthor = (author) => updatePhotos((photo) => ({
    ...photo,
    comments: photo.comments.map((comment) => (comment.author.id === author.id ? { ...comment, author } : comment)),
  }));

  const renderGrid = (group) => (
    <PhotoGrid
      photos={group.photos}
      path={group.path}
      onOpen={(photoId) => setOpened({ key: group.key, photoId })}
      onDeleted={(photoId) => updatePhoto(photoId, () => [])}
    />
  );

  const renderAlbum = (group) => (
    <details className="photo-album" key={group.key} open={startExpanded}>
      <summary>{group.title} <span>{group.photos.length}</span></summary>
      {group.albumId && (
        <PhotoAlbumActions
          album={group}
          path={`${albumPath}/${group.albumId}`}
          canAssign={canAssign}
          onAddPhotos={() => setUploadPath(group.path)}
          onChanged={reloadGallery}
        />
      )}
      {renderGrid(group)}
    </details>
  );

  const [ownPhotos, ...albums] = groups?.filter(({ key, photos }) => key !== 'tagged' || photos.length) ?? [];
  const isEmpty = ownPhotos && !ownPhotos.photos.length && !albums.length;
  const openedGroup = opened && groups?.find(({ key }) => key === opened.key);
  const isPhotoOpen = openedGroup?.photos.some(({ id }) => id === opened.photoId);

  return (
    <section className="person-photos" aria-label="Photos">
      <div className="person-photo-actions">
        {!startExpanded && (
          <button
            type="button"
            className="import-modal-secondary"
            aria-expanded={isExpanded}
            aria-controls={galleryId}
            onClick={() => {
              if (isExpanded) setIsExpanded(false);
              else reloadGallery();
            }}
          >
            Photos
          </button>
        )}
        <button type="button" className="import-modal-primary" onClick={() => setUploadPath(photoPath)}>Add photos</button>
        <button type="button" className="import-modal-secondary" onClick={() => setIsAlbumModalOpen(true)}>Add album</button>
      </div>
      <div id={galleryId} hidden={!isExpanded}>
        {isExpanded && <FaceScanStatus isOffer />}
        {error && <p className="import-modal-error" role="alert">{error}</p>}
        {!error && !groups && <p className="person-action-note" role="status">Loading photos…</p>}
        {isEmpty && <p className="person-action-note">No photos or albums yet.</p>}
        {ownPhotos?.photos.length > 0 && renderGrid(ownPhotos)}
        {albums.map(renderAlbum)}
      </div>
      {isPhotoOpen && (
        <PhotoViewer
          photos={openedGroup.photos}
          photoId={opened.photoId}
          path={openedGroup.path}
          canAssign={openedGroup.canAssign}
          onSelect={(photoId) => setOpened({ key: opened.key, photoId })}
          onChange={updatePhoto}
          onAuthorChange={updateAuthor}
          onClose={() => {
            setOpened(null);
            reloadGallery();
          }}
        />
      )}
      {uploadPath && (
        <PhotoUploadModal path={uploadPath} onUploaded={reloadGallery} onClose={() => setUploadPath(null)} />
      )}
      {isAlbumModalOpen && (
        <PhotoAlbumModal
          path={albumPath}
          onClose={() => setIsAlbumModalOpen(false)}
          onCreated={() => {
            setIsAlbumModalOpen(false);
            reloadGallery();
          }}
        />
      )}
    </section>
  );
}

PersonPhotos.propTypes = {
  basePath: PropTypes.string.isRequired,
  canAssign: PropTypes.bool,
  startExpanded: PropTypes.bool,
  onCountChange: PropTypes.func,
};

export default PersonPhotos;
