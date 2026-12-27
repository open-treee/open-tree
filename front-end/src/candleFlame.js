const FLICKER_WAVES = [
  { frequency: 13.1, weight: 0.5 },
  { frequency: 7.3, weight: 0.3 },
  { frequency: 23.7, weight: 0.2 },
];
const SEED_STEP = 1;

const FLAME_HEIGHT = 9;
const FLAME_WIDTH = 2.6;
const FLICKER_HEIGHT = 0.12;
const FLICKER_WIDTH = 0.08;
const WIDTH_TIME_SCALE = 1.7;
const WIDTH_SEED_OFFSET = 3;
const SWAY = 0.06;
const SWAY_TIME_SCALE = 0.45;
const SWAY_SEED_OFFSET = 7;
const UPPER_WIDTH = 0.55;
const UPPER_HEIGHT = 0.55;
const UPPER_LEAN = 0.5;
const LOWER_HEIGHT = 0.2;
const BASE_DEPTH = 0.12;
const FULL_SCALE = 1;
const INNER_SCALE = 0.48;
const NO_OFFSET = 0;

const LEAN_PER_PIXEL_PER_SECOND = 0.0008;
const MAX_LEAN = 0.45;
const SPRING_STIFFNESS = 70;
const SPRING_DAMPING = 8;

const SMOKE_LIFE_SECONDS = 2.2;
const SMOKE_RISE = 9;
const SMOKE_DRIFT = 10;
const SMOKE_WOBBLE = 1.6;
const SMOKE_WOBBLE_FREQUENCY = 3.2;
const SMOKE_START_RADIUS = 0.5;
const SMOKE_END_RADIUS = 2.8;
const SMOKE_OPACITY = 0.38;
const NO_OPACITY = 0;
const LIFE_END = 1;

const HASH_MULTIPLIER = 31;
const HASH_MODULUS = 9973;

export const flicker = (time, seed) => FLICKER_WAVES.reduce((sum, { frequency, weight }, index) => (
  sum + weight * Math.sin(time * frequency + seed * (index + SEED_STEP))
), NO_OFFSET);

export const seedFrom = (text) => [...String(text)]
  .reduce((hash, character) => (hash * HASH_MULTIPLIER + character.charCodeAt(NO_OFFSET)) % HASH_MODULUS, NO_OFFSET);

export const flameShape = ({ time, seed, lean }) => {
  const height = FLAME_HEIGHT * (FULL_SCALE + FLICKER_HEIGHT * flicker(time, seed));
  const width = FLAME_WIDTH * (FULL_SCALE + FLICKER_WIDTH * flicker(time * WIDTH_TIME_SCALE, seed + WIDTH_SEED_OFFSET));
  const tipX = (lean + SWAY * flicker(time * SWAY_TIME_SCALE, seed + SWAY_SEED_OFFSET)) * height;
  const outline = (scale) => [
    [tipX * scale, -height * scale],
    [(width * UPPER_WIDTH + tipX * UPPER_LEAN) * scale, -height * UPPER_HEIGHT * scale],
    [width * scale, -height * LOWER_HEIGHT * scale],
    [NO_OFFSET, height * BASE_DEPTH * scale],
    [-width * scale, -height * LOWER_HEIGHT * scale],
    [(-width * UPPER_WIDTH + tipX * UPPER_LEAN) * scale, -height * UPPER_HEIGHT * scale],
  ];
  return { outer: outline(FULL_SCALE), inner: outline(INNER_SCALE), tip: [tipX, -height], height };
};

export const panLean = (velocity) => Math.max(-MAX_LEAN, Math.min(MAX_LEAN, -velocity * LEAN_PER_PIXEL_PER_SECOND));

export const leanStep = ({ angle, speed }, target, seconds) => {
  const acceleration = SPRING_STIFFNESS * (target - angle) - SPRING_DAMPING * speed;
  const nextSpeed = speed + acceleration * seconds;
  return { angle: angle + nextSpeed * seconds, speed: nextSpeed };
};

export const smokeStep = (particle, seconds, lean) => {
  const age = particle.age + seconds;
  if (age < NO_OFFSET) {
    return { ...particle, age, opacity: NO_OPACITY };
  }

  const progress = age / SMOKE_LIFE_SECONDS;
  const wobble = Math.sin(age * SMOKE_WOBBLE_FREQUENCY + particle.phase) * SMOKE_WOBBLE;
  return {
    ...particle,
    age,
    x: particle.x + (lean * SMOKE_DRIFT + wobble) * seconds,
    y: particle.y - SMOKE_RISE * seconds,
    radius: SMOKE_START_RADIUS + (SMOKE_END_RADIUS - SMOKE_START_RADIUS) * Math.min(progress, LIFE_END),
    opacity: progress < LIFE_END ? SMOKE_OPACITY * (LIFE_END - progress) : NO_OPACITY,
    alive: progress < LIFE_END,
  };
};
