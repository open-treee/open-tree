const photoStart = 0;
const photoEnd = 1;
const squareRatio = 1;
const half = 2;
const defaultSide = 0.2;
const facePadding = 1.35;
const minFrameSize = 0.01;

export const minSide = 0.04;
export const maxSide = 0.8;
export const sideStep = 0.01;

export const clamp = (value, min, max) => Math.min(Math.max(value, min), max);

export const frameAround = ({ point, side }, ratio) => {
  const width = Math.min(ratio > squareRatio ? side / ratio : side, photoEnd);
  const height = Math.min(ratio > squareRatio ? side : side * ratio, photoEnd);
  return {
    x: clamp(point.x - width / half, photoStart, photoEnd - width),
    y: clamp(point.y - height / half, photoStart, photoEnd - height),
    width,
    height,
  };
};

export const faceTargets = ({ width, height, boxes }) => boxes.map((box) => ({
  point: { x: (box.x + box.width / half) / width, y: (box.y + box.height / half) / height },
  side: clamp((Math.max(box.width, box.height) * facePadding) / Math.min(width, height), minSide, maxSide),
}));

export const centerOf = ({ x, y, width, height }) => ({ x: x + width / half, y: y + height / half });

const withoutRepeats = (faces) => faces.reduce((kept, face) => (
  kept.some(({ box }) => contains(box, centerOf(face.box))) ? kept : [...kept, face]
), []);

export const facePayload = ({ width, height, faces: foundFaces }) => {
  const faces = withoutRepeats(foundFaces);
  const targets = faceTargets({ width, height, boxes: faces.map(({ box }) => box) });
  return faces.map(({ box, descriptor }, index) => ({
    ...frameAround(targets[index], width / height), pixels: Math.round(Math.min(box.width, box.height)), descriptor,
  })).filter((face) => Math.min(face.width, face.height) >= minFrameSize);
};

export const targetOf = (frame, ratio) => ({
  point: centerOf(frame),
  side: ratio > squareRatio ? frame.height : frame.width,
});

const contains = (frame, { x, y }) => (
  x >= frame.x && x <= frame.x + frame.width && y >= frame.y && y <= frame.y + frame.height
);

const typicalSide = (faces) => {
  const sides = faces.map(({ side }) => side).sort((first, second) => first - second);
  return sides[Math.floor(sides.length / half)] ?? defaultSide;
};

export const targetAt = (point, faces, ratio, side = typicalSide(faces)) => (
  faces.find((face) => contains(frameAround(face, ratio), point)) || { point, side }
);

export const centerTarget = { point: { x: photoEnd / half, y: photoEnd / half }, side: defaultSide };
