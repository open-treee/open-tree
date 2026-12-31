import { useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import Icon from './Icon';
import PhotoPanel from './PhotoPanel';
import PhotoStage from './PhotoStage';
import { photoSides } from './photoSides';
import { shortcuts } from './shortcuts';
import { usePhotoFaces } from './usePhotoFaces';
import { useShortcut } from './useShortcut';
import './PhotoViewer.css';

const oneStep = 1;

function PhotoViewer({ photos, photoId, path, canAssign, onSelect, onChange, onAuthorChange, onAvatarChange, onClose }) {
  const dialogRef = useRef(null);
  const screenRef = useRef(null);
  const [isPanelOpen, setIsPanelOpen] = useState(true);
  const [ratio, setRatio] = useState(null);
  const [side, setSide] = useState(null);
  const [target, setTarget] = useState(null);
  const [highlightedTagId, setHighlightedTagId] = useState(null);
  const [highlightedFaceId, setHighlightedFaceId] = useState(null);
  const index = photos.findIndex(({ id }) => id === photoId);
  const photo = photos[index];
  const { faces, suggestions, reloadFaces } = usePhotoFaces(photo);
  const previousPhoto = photos[index - oneStep];
  const nextPhoto = photos[index + oneStep];

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => dialog.close();
  }, []);

  const openPhoto = (next) => {
    if (!next) return;
    setRatio(null);
    setSide(null);
    setTarget(null);
    setHighlightedTagId(null);
    setHighlightedFaceId(null);
    onSelect(next.id);
  };

  const changeTarget = (next) => {
    setTarget(next);
    if (!next) return;
    setIsPanelOpen(true);
    if (side) setSide(photoSides.front);
  };

  const changeBack = (backUrl) => {
    onChange(photo.id, (current) => ({ ...current, back_url: backUrl }));
    setSide(backUrl ? photoSides.back : null);
  };

  const addTags = (tags) => tags.forEach((tag) => {
    onChange(tag.photo_id, (current) => ({ ...current, tags: [...current.tags, tag] }));
  });

  const leavePhoto = () => {
    if (nextPhoto || previousPhoto) openPhoto(nextPhoto || previousPhoto);
    else onClose();
    onChange(photo.id, () => []);
  };

  const toggleFullscreen = () => {
    if (document.fullscreenElement) document.exitFullscreen();
    else screenRef.current.requestFullscreen();
  };

  const goBack = () => {
    if (target) setTarget(null);
    else onClose();
  };

  useShortcut(shortcuts.previousPhoto, () => openPhoto(previousPhoto), dialogRef);
  useShortcut(shortcuts.nextPhoto, () => openPhoto(nextPhoto), dialogRef);

  useEffect(() => {
    const handleKeyDown = (event) => {
      if (event.key !== 'Escape' || dialogRef.current.querySelector('dialog[open]')) return;
      event.preventDefault();
      event.stopPropagation();
      if (!event.target.closest('form')) goBack();
    };
    window.addEventListener('keydown', handleKeyDown, true);
    return () => window.removeEventListener('keydown', handleKeyDown, true);
  });

  return (
    <dialog
      className="photo-viewer"
      ref={dialogRef}
      aria-label="Photo"
      onCancel={(event) => {
        event.preventDefault();
        if (event.target === dialogRef.current) goBack();
      }}
      onClose={() => {
        if (!dialogRef.current.open) onClose();
      }}
    >
      <div className="photo-viewer-screen" ref={screenRef} data-panel-open={isPanelOpen}>
        <header className="photo-viewer-bar">
          <span>{index + oneStep} of {photos.length}</span>
          <div>
            <button
              type="button"
              aria-label="Details and comments"
              title="Details and comments"
              aria-pressed={isPanelOpen}
              onClick={() => setIsPanelOpen((current) => !current)}
            >
              <Icon name="panel" />
            </button>
            {document.fullscreenEnabled && (
              <button type="button" aria-label="Full screen" title="Full screen" onClick={toggleFullscreen}>
                <Icon name="expand" />
              </button>
            )}
            <button type="button" aria-label="Close" title="Close" onClick={onClose}><Icon name="close" /></button>
          </div>
        </header>
        <div className="photo-viewer-main">
          <PhotoStage
            key={photo.id}
            photo={photo}
            faces={faces}
            suggestions={suggestions}
            highlightedFaceId={highlightedFaceId}
            ratio={ratio}
            onRatioChange={setRatio}
            side={side}
            onSideChange={setSide}
            target={target}
            onTargetChange={changeTarget}
            highlightedTagId={highlightedTagId}
            onHighlight={setHighlightedTagId}
          />
          {previousPhoto && (
            <button type="button" className="photo-viewer-step" aria-label="Previous photo" onClick={() => openPhoto(previousPhoto)}>
              <Icon name="previous" />
            </button>
          )}
          {nextPhoto && (
            <button
              type="button"
              className="photo-viewer-step photo-viewer-step--next"
              aria-label="Next photo"
              onClick={() => openPhoto(nextPhoto)}
            >
              <Icon name="next" />
            </button>
          )}
        </div>
        <aside className="photo-panel" hidden={!isPanelOpen} aria-label="Details and comments">
          <PhotoPanel
            key={photo.id}
            photo={photo}
            path={path}
            canAssign={canAssign}
            ratio={ratio}
            target={target}
            onTargetChange={changeTarget}
            highlightedTagId={highlightedTagId}
            onHighlight={setHighlightedTagId}
            suggestions={suggestions}
            onHighlightFace={setHighlightedFaceId}
            onFacesChange={reloadFaces}
            onChange={(change) => onChange(photo.id, change)}
            onSigned={addTags}
            onBackChange={changeBack}
            onAuthorChange={onAuthorChange}
            onAvatarChange={onAvatarChange}
            onRemoved={leavePhoto}
          />
        </aside>
      </div>
    </dialog>
  );
}

PhotoViewer.propTypes = {
  photos: PropTypes.arrayOf(PropTypes.shape({ id: PropTypes.number.isRequired })).isRequired,
  photoId: PropTypes.number.isRequired,
  path: PropTypes.string,
  canAssign: PropTypes.bool,
  onSelect: PropTypes.func.isRequired,
  onChange: PropTypes.func.isRequired,
  onAuthorChange: PropTypes.func.isRequired,
  onAvatarChange: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default PhotoViewer;
