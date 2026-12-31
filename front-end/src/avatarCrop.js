import { centerOf, clamp } from './photoFrames.js';

const half = 2;
const naturalScale = 1;
const spaceAroundFace = 1.6;

export const stageSize = 320;
export const circleSize = 220;
export const maxScale = 3;
export const maxZoomLevel = 100;

export const smallestScale = ({ width, height }) => Math.min(circleSize / width, circleSize / height, naturalScale);

const zoomRange = (image) => maxScale / smallestScale(image);

export const zoomLevelOf = (image, scale) => (
  Math.round((maxZoomLevel * Math.log(scale / smallestScale(image))) / Math.log(zoomRange(image)))
);

export const scaleAtLevel = (image, level) => smallestScale(image) * zoomRange(image) ** (level / maxZoomLevel);

export const zoomedView = (image, view, scale) => ({ ...view, scale: clamp(scale, smallestScale(image), maxScale) });

export const movedView = ({ center, scale }, { x, y }) => ({
  center: { x: center.x - x / scale, y: center.y - y / scale },
  scale,
});

export const startView = (image, face) => {
  if (!face) return { center: { x: image.width / half, y: image.height / half }, scale: smallestScale(image) };

  const { x, y } = centerOf(face);
  const side = Math.max(face.width * image.width, face.height * image.height) * spaceAroundFace;
  return zoomedView(image, { center: { x: x * image.width, y: y * image.height } }, circleSize / side);
};

export const placement = (image, { center, scale }, size) => ({
  x: size / half - center.x * scale,
  y: size / half - center.y * scale,
  width: image.width * scale,
  height: image.height * scale,
});
