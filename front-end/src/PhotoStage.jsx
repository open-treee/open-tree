import { useMemo, useState } from 'react';
import PropTypes from 'prop-types';
import { personPagePath } from './familyTreeSelection';
import { frameAround, targetAt, targetOf } from './photoFrames';
import { photoSides } from './photoSides';

const wholePercent = 100;
const percent = (share) => `${share * wholePercent}%`;
const lowestLabelPosition = 0.88;

const frameStyle = ({ x, y, width, height }) => ({
  left: percent(x), top: percent(y), width: percent(width), height: percent(height),
});

const labelClass = ({ y, height }) => (
  y + height > lowestLabelPosition ? 'photo-frame-label photo-frame-label--above' : 'photo-frame-label'
);

const ratioOf = ({ currentTarget }) => currentTarget.naturalWidth / currentTarget.naturalHeight;

const pointAt = ({ currentTarget, clientX, clientY }) => {
  const { left, top, width, height } = currentTarget.getBoundingClientRect();
  return { x: (clientX - left) / width, y: (clientY - top) / height };
};

function PhotoStage({
  photo, faces: savedFaces, suggestions, highlightedFaceId, ratio, onRatioChange, side, onSideChange, target, onTargetChange, highlightedTagId, onHighlight,
}) {
  const [backRatio, setBackRatio] = useState(null);
  const isBack = side === photoSides.back;
  const faces = useMemo(() => (ratio ? savedFaces.map((face) => targetOf(face, ratio)) : []), [savedFaces, ratio]);
  const [hovered, setHovered] = useState(null);
  const hoveredFrame = hovered && ratio && !target ? frameAround(hovered, ratio) : null;
  const pinnedFrame = target && ratio ? frameAround(target, ratio) : null;

  const followPointer = (event) => {
    setHovered(event.target.closest('[data-photo-tag]') ? null : targetAt(pointAt(event), faces, ratio));
  };

  const pinFrame = (event) => {
    if (ratio) onTargetChange(targetAt(pointAt(event), faces, ratio, target?.side));
  };

  return (
    <div className="photo-stage">
      <div className="photo-card" data-side={side}>
        <div
          className={`photo-stage-image ${target ? 'photo-stage-image--tagging' : ''}`}
          style={{ '--photo-ratio': ratio || undefined }}
          aria-hidden={isBack}
          onPointerMove={followPointer}
          onPointerLeave={() => setHovered(null)}
          onClick={pinFrame}
        >
          <img
            src={photo.image_url}
            alt={photo.description || photo.filename || 'Photo'}
            draggable="false"
            onLoad={(event) => onRatioChange(ratioOf(event))}
          />
          {ratio && photo.tags.map((tag) => (
            <a
              key={tag.id}
              className={`photo-frame photo-frame--tag ${highlightedTagId === tag.id ? 'photo-frame--highlighted' : ''}`}
              style={frameStyle(tag)}
              href={tag.person ? personPagePath(tag.person.id) : undefined}
              target="_blank"
              tabIndex={-1}
              aria-label={tag.name}
              data-photo-tag
              onClick={(event) => event.stopPropagation()}
              onPointerEnter={() => onHighlight(tag.id)}
              onPointerLeave={() => onHighlight(null)}
            >
              <span className={labelClass(tag)}>{tag.name}</span>
            </a>
          ))}
          {ratio && !target && suggestions.map(({ face, tag }) => (
            <span
              key={face.id}
              className={`photo-frame photo-frame--suggested ${highlightedFaceId === face.id ? 'photo-frame--highlighted' : ''}`}
              style={frameStyle(face)}
            >
              <span className={labelClass(face)}>{tag.name}?</span>
            </span>
          ))}
          {hoveredFrame && (
            <span className="photo-frame photo-frame--hover" style={frameStyle(hoveredFrame)}>
              <span className={labelClass(hoveredFrame)}>Who is this?</span>
            </span>
          )}
          {pinnedFrame && (
            <span className="photo-stage-shade">
              <span className="photo-frame photo-frame--pinned" style={frameStyle(pinnedFrame)} />
            </span>
          )}
        </div>
        {photo.back_url && (
          <div className="photo-stage-back" style={{ '--photo-ratio': backRatio || undefined }} aria-hidden={!isBack}>
            <img src={photo.back_url} alt="Back side of the photo" draggable="false" onLoad={(event) => setBackRatio(ratioOf(event))} />
          </div>
        )}
      </div>
      {photo.back_url && (
        <button
          type="button"
          className="photo-flip"
          aria-label="Back side"
          aria-pressed={isBack}
          title={isBack ? 'Turn to the front' : 'Turn to the back'}
          onClick={() => {
            onTargetChange(null);
            onSideChange(isBack ? photoSides.front : photoSides.back);
          }}
        >
          <span>Front</span>
          <span>Back</span>
        </button>
      )}
    </div>
  );
}

PhotoStage.propTypes = {
  photo: PropTypes.object.isRequired,
  faces: PropTypes.arrayOf(PropTypes.object).isRequired,
  suggestions: PropTypes.arrayOf(PropTypes.object).isRequired,
  highlightedFaceId: PropTypes.number,
  ratio: PropTypes.number,
  side: PropTypes.oneOf(Object.values(photoSides)),
  onSideChange: PropTypes.func.isRequired,
  onRatioChange: PropTypes.func.isRequired,
  target: PropTypes.shape({ side: PropTypes.number.isRequired }),
  onTargetChange: PropTypes.func.isRequired,
  highlightedTagId: PropTypes.number,
  onHighlight: PropTypes.func.isRequired,
};

export default PhotoStage;
