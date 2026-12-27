import test from 'node:test';
import assert from 'node:assert/strict';
import { facePayload, faceTargets, frameAround, targetAt, targetOf } from './photoFrames.js';

const landscape = 2;
const portrait = 0.5;

test('keeps a frame square on the photo whatever its proportions', () => {
  const target = { point: { x: 0.5, y: 0.5 }, side: 0.2 };

  assert.deepEqual(frameAround(target, landscape), { x: 0.45, y: 0.4, width: 0.1, height: 0.2 });
  assert.deepEqual(frameAround(target, portrait), { x: 0.4, y: 0.45, width: 0.2, height: 0.1 });
});

test('keeps a frame inside the photo near its edges', () => {
  assert.deepEqual(frameAround({ point: { x: 0, y: 1 }, side: 0.2 }, landscape), { x: 0, y: 0.8, width: 0.1, height: 0.2 });
});

test('snaps to the face under the cursor and otherwise follows it with the size of the other faces', () => {
  const faces = faceTargets({ width: 1000, height: 500, boxes: [{ x: 100, y: 100, width: 80, height: 100 }] });

  assert.deepEqual(targetAt({ x: 0.15, y: 0.25 }, faces, landscape), faces[0]);
  assert.deepEqual(targetAt({ x: 0.9, y: 0.9 }, faces, landscape), { point: { x: 0.9, y: 0.9 }, side: faces[0].side });
});

test('uses a default frame size when no faces are found and keeps a chosen one', () => {
  const point = { x: 0.5, y: 0.5 };

  assert.ok(targetAt(point, [], landscape).side > 0);
  assert.equal(targetAt(point, [], landscape, 0.4).side, 0.4);
});

test('saves a found face as a square frame that gives the same target back', () => {
  const faces = [{ box: { x: 100, y: 100, width: 80, height: 100 }, descriptor: [0.1] }];

  for (const [width, height] of [[1000, 500], [500, 1000]]) {
    const [saved] = facePayload({ width, height, faces });
    const [target] = faceTargets({ width, height, boxes: [faces[0].box] });
    const restored = targetOf(saved, width / height);

    assert.deepEqual([saved.pixels, saved.descriptor], [80, [0.1]]);
    assert.ok(Math.abs(saved.width * width - saved.height * height) < 1e-6);
    assert.ok([restored.side - target.side, restored.point.x - target.point.x, restored.point.y - target.point.y]
      .every((difference) => Math.abs(difference) < 1e-9));
  }
});

test('leaves out faces that are too narrow to be saved on a panorama', () => {
  const faces = [{ box: { x: 10, y: 10, width: 15, height: 15 }, descriptor: [0.1] }];

  assert.deepEqual(facePayload({ width: 6000, height: 1000, faces }), []);
});

test('saves a face found twice only once and keeps its neighbour', () => {
  const found = [[100, 100], [110, 105], [200, 100]].map(([x, y]) => ({ box: { x, y, width: 80, height: 100 }, descriptor: [x] }));

  assert.deepEqual(
    facePayload({ width: 1000, height: 500, faces: found }).map(({ descriptor }) => descriptor),
    [[100], [200]],
  );
});
