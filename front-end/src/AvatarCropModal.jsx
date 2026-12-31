import { useEffect, useMemo, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import {
  circleSize, maxZoomLevel, movedView, placement, scaleAtLevel, stageSize, startView, zoomedView, zoomLevelOf,
} from './avatarCrop';
import FormDialog from './FormDialog';
import { useImage } from './useImage';

const wheelZoom = 1.05;
const backgroundColor = '#ffffff';
const outputType = 'image/jpeg';
const outputQuality = 0.9;
const outputName = 'avatar.jpg';

const draw = (canvas, image, view) => {
  const { x, y, width, height } = placement(image, view, canvas.width);
  const context = canvas.getContext('2d');
  context.fillStyle = backgroundColor;
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.drawImage(image, x, y, width, height);
};

const croppedFile = async (image, view, name) => {
  const canvas = document.createElement('canvas');
  canvas.width = circleSize;
  canvas.height = circleSize;
  draw(canvas, image, view);
  const blob = await new Promise((resolve) => { canvas.toBlob(resolve, outputType, outputQuality); });
  if (!blob) throw new Error('The browser could not crop the photo');
  return new File([blob], name, { type: outputType });
};

function AvatarCropModal({ source, face, onCancel, onSave }) {
  const canvasRef = useRef(null);
  const zoomRef = useRef(null);
  const pointerRef = useRef(null);
  const { image, hasFailed } = useImage(source);
  const firstView = useMemo(() => image && startView(image, face), [image, face]);
  const [changedView, setChangedView] = useState(null);
  const view = changedView ?? firstView;

  useEffect(() => {
    if (image) zoomRef.current.focus();
  }, [image]);

  useEffect(() => {
    if (image) draw(canvasRef.current, image, view);
  }, [image, view]);

  const changeView = (change) => {
    if (image) setChangedView((current) => change(current ?? firstView));
  };

  const startDrag = (event) => {
    event.currentTarget.setPointerCapture(event.pointerId);
    pointerRef.current = { x: event.clientX, y: event.clientY };
  };

  const drag = ({ clientX: x, clientY: y }) => {
    if (!pointerRef.current) return;
    const shift = { x: x - pointerRef.current.x, y: y - pointerRef.current.y };
    pointerRef.current = { x, y };
    changeView((current) => movedView(current, shift));
  };

  const endDrag = () => {
    pointerRef.current = null;
  };

  const zoomWithWheel = ({ deltaY }) => changeView((current) => (
    zoomedView(image, current, deltaY > 0 ? current.scale / wheelZoom : current.scale * wheelZoom)
  ));

  return (
    <FormDialog
      title="Crop avatar"
      submitLabel="Save photo"
      canSave={Boolean(image)}
      onSubmit={async () => onSave(await croppedFile(image, view, source.name || outputName))}
      onClose={onCancel}
    >
      {() => (
        <>
          {hasFailed ? (
            <p className="import-modal-error" role="alert">Could not open this photo. Choose another one.</p>
          ) : (
            <p className="import-modal-subtitle">
              {image ? 'Drag to position. Scroll or use the slider to zoom. Press Enter to save.' : 'Opening the photo…'}
            </p>
          )}
          <div className="cropper-stage" onWheel={zoomWithWheel}>
            <canvas
              ref={canvasRef}
              width={stageSize}
              height={stageSize}
              onPointerDown={startDrag}
              onPointerMove={drag}
              onPointerUp={endDrag}
              onPointerCancel={endDrag}
            />
            <div className="cropper-circle" style={{ width: circleSize, height: circleSize }} />
          </div>
          <label>
            Zoom
            <input
              ref={zoomRef}
              type="range"
              max={maxZoomLevel}
              value={image ? zoomLevelOf(image, view.scale) : 0}
              disabled={!image}
              onChange={({ target }) => {
                const scale = scaleAtLevel(image, Number(target.value));
                changeView((current) => zoomedView(image, current, scale));
              }}
            />
          </label>
        </>
      )}
    </FormDialog>
  );
}

AvatarCropModal.propTypes = {
  source: PropTypes.oneOfType([PropTypes.string, PropTypes.instanceOf(Blob)]).isRequired,
  face: PropTypes.shape({
    x: PropTypes.number.isRequired,
    y: PropTypes.number.isRequired,
    width: PropTypes.number.isRequired,
    height: PropTypes.number.isRequired,
  }),
  onCancel: PropTypes.func.isRequired,
  onSave: PropTypes.func.isRequired,
};

export default AvatarCropModal;
