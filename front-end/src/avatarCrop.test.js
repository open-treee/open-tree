import test from 'node:test';
import assert from 'node:assert/strict';
import {
  circleSize, maxScale, maxZoomLevel, movedView, placement, scaleAtLevel, smallestScale, startView, zoomedView, zoomLevelOf,
} from './avatarCrop.js';

const image = { width: 1600, height: 1000 };
const face = { x: 0.75, y: 0.3, width: 0.1, height: 0.16 };
const faceCenter = { x: 1280, y: 380 };
const middle = circleSize / 2;

const inCircle = (view, { x, y }) => {
  const placed = placement(image, view, circleSize);
  return { x: Math.round(placed.x + x * view.scale), y: Math.round(placed.y + y * view.scale) };
};

test('shows the whole photo in the circle when nobody is signed on it', () => {
  const view = startView(image);

  assert.equal(view.scale, smallestScale(image));
  assert.deepEqual(inCircle(view, { x: 800, y: 500 }), { x: middle, y: middle });
});

test('starts with the signed face in the middle, larger than on the whole photo', () => {
  const view = startView(image, face);

  assert.deepEqual(inCircle(view, faceCenter), { x: middle, y: middle });
  assert.ok(view.scale > smallestScale(image));
  assert.ok(face.width * image.width * view.scale < circleSize);
});

test('does not enlarge a tiny face over the limit', () => {
  assert.equal(startView(image, { ...face, width: 0.01, height: 0.016 }).scale, maxScale);
});

test('keeps the same point in the middle while zooming', () => {
  const view = startView(image, face);
  const zoomed = zoomedView(image, view, view.scale * 2);

  assert.deepEqual(inCircle(zoomed, faceCenter), { x: middle, y: middle });
});

test('zooms only within the limits', () => {
  const view = startView(image);

  assert.equal(zoomedView(image, view, 0).scale, smallestScale(image));
  assert.equal(zoomedView(image, view, maxScale + 1).scale, maxScale);
});

test('covers every zoom with whole levels of the slider', () => {
  assert.equal(zoomLevelOf(image, smallestScale(image)), 0);
  assert.equal(zoomLevelOf(image, maxScale), maxZoomLevel);
  for (let level = 0; level <= maxZoomLevel; level += 1) {
    assert.equal(zoomLevelOf(image, scaleAtLevel(image, level)), level);
  }
});

test('moves the photo together with the pointer at any zoom', () => {
  const view = zoomedView(image, startView(image, face), 2);

  assert.deepEqual(inCircle(movedView(view, { x: 30, y: -20 }), faceCenter), { x: middle + 30, y: middle - 20 });
});
