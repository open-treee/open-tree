import { useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import { useDismissOnOutsideClick } from './useDismissOnOutsideClick';

const canvasSize = 320;
const circleSize = 220;
const maxScale = 3;
const wheelStep = 0.05;

// Where the image sits on the stage canvas, centred and moved by the drag offset.
const placement = (image, scale, offset) => {
  const width = image.width * scale;
  const height = image.height * scale;
  return { x: (canvasSize - width) / 2 + offset.x, y: (canvasSize - height) / 2 + offset.y, width, height };
};

// Crops the chosen image to the circle. Pointer events, so dragging works with a finger as well as a mouse.
function AvatarCropModal({ file, onCancel, onSave }) {
  const modalRef = useRef(null);
  const canvasRef = useRef(null);
  const dragStartRef = useRef(null);
  const [image, setImage] = useState(null);
  const [minScale, setMinScale] = useState(1);
  const [scale, setScale] = useState(1);
  const [offset, setOffset] = useState({ x: 0, y: 0 });

  useDismissOnOutsideClick(true, modalRef, onCancel);

  useEffect(() => {
    const objectUrl = URL.createObjectURL(file);
    const nextImage = new Image();
    nextImage.onload = () => {
      const fitScale = Math.min(circleSize / nextImage.width, circleSize / nextImage.height, 1);
      setMinScale(fitScale);
      setScale(fitScale);
      setOffset({ x: 0, y: 0 });
      setImage(nextImage);
    };
    nextImage.src = objectUrl;
    return () => URL.revokeObjectURL(objectUrl);
  }, [file]);

  useEffect(() => {
    if (!image) {
      return;
    }
    const context = canvasRef.current.getContext('2d');
    const { x, y, width, height } = placement(image, scale, offset);
    context.fillStyle = '#ffffff';
    context.fillRect(0, 0, canvasSize, canvasSize);
    context.drawImage(image, x, y, width, height);
  }, [image, scale, offset]);

  const save = async () => {
    if (!image) {
      return;
    }
    const output = document.createElement('canvas');
    output.width = circleSize;
    output.height = circleSize;
    const context = output.getContext('2d');
    const { x, y, width, height } = placement(image, scale, offset);
    const cropStart = (canvasSize - circleSize) / 2;
    context.fillStyle = '#ffffff';
    context.fillRect(0, 0, circleSize, circleSize);
    context.drawImage(image, x - cropStart, y - cropStart, width, height);
    const blob = await new Promise((resolve) => output.toBlob(resolve, 'image/jpeg', 0.9));
    if (blob) {
      onSave(new File([blob], file.name || 'avatar.jpg', { type: blob.type }));
    }
  };

  const saveRef = useRef(save);
  saveRef.current = save;
  useEffect(() => {
    const handleKeyDown = (event) => {
      if (event.key === 'Enter') {
        event.preventDefault();
        saveRef.current();
      }
    };
    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, []);

  const startDrag = (event) => {
    event.preventDefault();
    event.currentTarget.setPointerCapture(event.pointerId);
    dragStartRef.current = { x: event.clientX - offset.x, y: event.clientY - offset.y };
  };

  const drag = (event) => {
    if (dragStartRef.current) {
      setOffset({ x: event.clientX - dragStartRef.current.x, y: event.clientY - dragStartRef.current.y });
    }
  };

  const endDrag = () => {
    dragStartRef.current = null;
  };

  const zoomWithWheel = (event) => {
    const delta = event.deltaY > 0 ? -wheelStep : wheelStep;
    setScale((current) => Math.min(maxScale, Math.max(minScale, Number((current + delta).toFixed(2)))));
  };

  return (
    <div className="crop-modal-overlay" role="dialog" aria-modal="true" aria-label="Crop avatar">
      <div className="crop-modal" ref={modalRef}>
        <div className="crop-modal-header">
          <h3>Crop avatar</h3>
          <button type="button" onClick={onCancel} className="crop-modal-close" aria-label="Close">
            ✕
          </button>
        </div>
        <p className="crop-modal-subtitle">Drag to position. Scroll or use the slider to zoom. Press Enter to save.</p>
        <div className="cropper-stage" onWheel={zoomWithWheel}>
          <canvas
            ref={canvasRef}
            width={canvasSize}
            height={canvasSize}
            style={{ touchAction: 'none' }}
            onPointerDown={startDrag}
            onPointerMove={drag}
            onPointerUp={endDrag}
            onPointerCancel={endDrag}
          />
          <div className="cropper-circle" style={{ width: circleSize, height: circleSize }} />
        </div>
        <label className="cropper-zoom">
          Zoom
          <input
            type="range"
            min={minScale}
            max={maxScale}
            step="0.01"
            value={scale}
            onChange={(event) => setScale(Number(event.target.value))}
          />
        </label>
        <div className="crop-modal-actions">
          <button type="button" className="crop-modal-secondary" onClick={onCancel}>
            Cancel
          </button>
          <button type="button" className="crop-modal-primary" onClick={save} disabled={!image}>
            Save photo
          </button>
        </div>
      </div>
    </div>
  );
}

AvatarCropModal.propTypes = {
  file: PropTypes.instanceOf(Blob).isRequired,
  onCancel: PropTypes.func.isRequired,
  onSave: PropTypes.func.isRequired,
};

export default AvatarCropModal;
