import test from 'node:test';
import assert from 'node:assert/strict';
import { flameShape, flicker, leanStep, panLean, seedFrom, smokeStep } from './candleFlame.js';

const SAMPLES = 500;
const SAMPLE_STEP_SECONDS = 0.037;
const SEED = 42;
const FRAME_SECONDS = 1 / 60;
const SETTLE_SECONDS = 3;
const DRAG_RIGHT_PIXELS_PER_SECOND = 400;
const VERY_FAST_DRAG = 100000;
const LEAN_LEFT = -0.5;
const SMOKE_STEP_SECONDS = 0.5;
const SMOKE_LIFETIME_SECONDS = 3;
const TOLERANCE = 0.01;

const times = Array.from({ length: SAMPLES }, (_, index) => index * SAMPLE_STEP_SECONDS);

test('flickers within a steady range', () => {
  times.forEach((time) => {
    assert.ok(Math.abs(flicker(time, SEED)) <= 1);
  });
});

test('leans the flame tip towards the lean and keeps the core smaller', () => {
  const upright = flameShape({ time: 0, seed: SEED, lean: 0 });
  const leaning = flameShape({ time: 0, seed: SEED, lean: LEAN_LEFT });
  const [uprightTip] = upright.tip;
  const [leaningTip] = leaning.tip;

  assert.ok(leaningTip < uprightTip);
  assert.ok(Math.abs(leaning.inner[0][1]) < Math.abs(leaning.outer[0][1]));
});

test('leans against the drag and never past the limit', () => {
  assert.ok(panLean(DRAG_RIGHT_PIXELS_PER_SECOND) < 0);
  assert.ok(panLean(-DRAG_RIGHT_PIXELS_PER_SECOND) > 0);
  assert.equal(panLean(VERY_FAST_DRAG), -panLean(-VERY_FAST_DRAG));
  assert.equal(panLean(0), -0);
});

test('swings past the target a little and then settles on it', () => {
  let state = { angle: 0, speed: 0 };
  let largest = 0;
  for (let time = 0; time < SETTLE_SECONDS; time += FRAME_SECONDS) {
    state = leanStep(state, LEAN_LEFT, FRAME_SECONDS);
    largest = Math.min(largest, state.angle);
  }

  assert.ok(largest < LEAN_LEFT);
  assert.ok(Math.abs(state.angle - LEAN_LEFT) < TOLERANCE);
});

test('smoke rises, drifts with the lean, fades and goes away', () => {
  const puff = { x: 0, y: 0, age: 0, phase: 0, alive: true };
  const later = smokeStep(puff, SMOKE_STEP_SECONDS, LEAN_LEFT);
  const gone = smokeStep(puff, SMOKE_LIFETIME_SECONDS, LEAN_LEFT);

  assert.ok(later.y < puff.y);
  assert.ok(later.x < puff.x);
  assert.ok(later.opacity > gone.opacity);
  assert.equal(gone.alive, false);
  assert.equal(smokeStep({ ...puff, age: -SMOKE_STEP_SECONDS }, FRAME_SECONDS, 0).opacity, 0);
});

test('gives each person a steady seed of their own', () => {
  assert.equal(seedFrom('a1b2'), seedFrom('a1b2'));
  assert.notEqual(seedFrom('a1b2'), seedFrom('c3d4'));
});
