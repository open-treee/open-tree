import { leanStep, panLean } from './candleFlame';

const MILLISECONDS_PER_SECOND = 1000;
const MAX_FRAME_SECONDS = 0.05;
const PAN_IDLE_MILLISECONDS = 120;
const VELOCITY_SMOOTHING = 0.6;
const NO_VELOCITY = 0;

const candles = new Set();
const pan = { x: null, zoom: null, time: 0, velocity: NO_VELOCITY };
let lean = { angle: NO_VELOCITY, speed: NO_VELOCITY };
let frame = null;
let lastFrameTime = null;

const prefersStillCandles = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

export const reportTreeView = ({ x, zoom }) => {
  const now = performance.now();
  const seconds = (now - pan.time) / MILLISECONDS_PER_SECOND;
  if (pan.x !== null && zoom === pan.zoom && seconds > NO_VELOCITY) {
    pan.velocity = pan.velocity * VELOCITY_SMOOTHING + ((x - pan.x) / seconds) * (1 - VELOCITY_SMOOTHING);
  }
  Object.assign(pan, { x, zoom, time: now });
};

const tick = (time) => {
  const seconds = Math.min((time - (lastFrameTime ?? time)) / MILLISECONDS_PER_SECOND, MAX_FRAME_SECONDS);
  lastFrameTime = time;
  if (performance.now() - pan.time > PAN_IDLE_MILLISECONDS) {
    pan.velocity = NO_VELOCITY;
  }
  lean = leanStep(lean, panLean(pan.velocity), seconds);
  candles.forEach((candle) => candle.update(time / MILLISECONDS_PER_SECOND, seconds, lean.angle));
  frame = candles.size ? requestAnimationFrame(tick) : null;
  if (!frame) {
    lastFrameTime = null;
  }
};

export const addCandle = (candle) => {
  candles.add(candle);
  candle.update(performance.now() / MILLISECONDS_PER_SECOND, NO_VELOCITY, lean.angle);
  if (!frame && !prefersStillCandles()) {
    frame = requestAnimationFrame(tick);
  }
  return () => {
    candles.delete(candle);
    candle.destroy();
  };
};
