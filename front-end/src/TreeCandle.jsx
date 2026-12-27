import { useEffect, useRef } from 'react';
import PropTypes from 'prop-types';
import Two from 'two.js';
import { addCandle } from './candleMotion';
import { flameShape, flicker, seedFrom, smokeStep } from './candleFlame';

const SCENE_WIDTH = 24;
const SCENE_HEIGHT = 48;
const HALF = 2;
const BODY_WIDTH = 6;
const BODY_HEIGHT = 12;
const BODY_RADIUS = 1.2;
const WICK_HEIGHT = 1.6;
const WICK_WIDTH = 0.7;
const FLAME_WICK_OVERLAP = 0.7;
const FLAME_BASE_Y = -(BODY_HEIGHT + WICK_HEIGHT * FLAME_WICK_OVERLAP);
const GLOW_RADIUS = 7;
const GLOW_CENTER_Y = -4;
const GLOW_OPACITY = 0.75;
const GLOW_FLICKER = 0.18;
const GLOW_TIME_SCALE = 0.8;
const GLOW_SEED_OFFSET = 11;
const FLAME_OPACITY = 0.95;
const FULL_OPACITY = 1;
const STILL = 0;
const ONE_INSTANCE = 1;
const UNIT_RADIUS = 1;
const SMOKE_PARTICLES = 10;
const PUFF_SIZE = 5;
const PUFF_STAGGER_SECONDS = 0.14;
const SMOKE_INTERVAL_MIN_SECONDS = 3;
const SMOKE_INTERVAL_SPREAD_SECONDS = 5;
const FULL_TURN = Math.PI * 2;
const NOT_FOUND = -1;
const FIRST_STOP = 0;
const MIDDLE_STOP = 0.5;
const LAST_STOP = 1;
const CLEAR = 0;

const stop = (offset, color, opacity = LAST_STOP) => new Two.Stop(offset, color, opacity);

const ownSpace = (gradient) => {
  gradient.units = 'userSpaceOnUse';
  return gradient;
};

const flamePath = (group, points, fill) => {
  const path = new Two.Path(points.map(([x, y]) => new Two.Anchor(x, y)), true, true);
  path.fill = fill;
  path.noStroke();
  group.add(path);
  return path;
};

const placeVertices = (path, points) => {
  points.forEach(([x, y], index) => path.vertices[index].set(x, y));
};

function createCandle(container, seed) {
  const two = new Two({ type: Two.Types.svg, width: SCENE_WIDTH, height: SCENE_HEIGHT, autostart: false });
  two.appendTo(container);
  const svg = two.renderer.domElement;
  svg.setAttribute('x', -SCENE_WIDTH / HALF);
  svg.setAttribute('y', -SCENE_HEIGHT);
  svg.style.overflow = 'visible';

  const candle = two.makeGroup();
  candle.translation.set(SCENE_WIDTH / HALF, SCENE_HEIGHT);
  const body = two.makeRoundedRectangle(CLEAR, -BODY_HEIGHT / HALF, BODY_WIDTH, BODY_HEIGHT, BODY_RADIUS);
  body.fill = ownSpace(two.makeLinearGradient(
    -BODY_WIDTH / HALF, CLEAR, BODY_WIDTH / HALF, CLEAR,
    stop(FIRST_STOP, '#e7d6b4'), stop(MIDDLE_STOP, '#fff9ea'), stop(LAST_STOP, '#cfb991'),
  ));
  body.noStroke();
  const wick = two.makeLine(CLEAR, -BODY_HEIGHT, CLEAR, -BODY_HEIGHT - WICK_HEIGHT);
  wick.stroke = '#2b2118';
  wick.linewidth = WICK_WIDTH;

  const flame = two.makeGroup();
  flame.translation.set(CLEAR, FLAME_BASE_Y);
  const glow = two.makeCircle(CLEAR, GLOW_CENTER_Y, GLOW_RADIUS);
  glow.fill = ownSpace(two.makeRadialGradient(CLEAR, CLEAR, GLOW_RADIUS,
    stop(FIRST_STOP, '#ffcf6b', GLOW_OPACITY), stop(LAST_STOP, '#ffb347', CLEAR)));
  glow.noStroke();
  flame.add(glow);
  const smoke = Array.from({ length: SMOKE_PARTICLES }, () => {
    const circle = two.makeCircle(CLEAR, CLEAR, UNIT_RADIUS);
    circle.fill = '#9ea4aa';
    circle.noStroke();
    circle.opacity = CLEAR;
    flame.add(circle);
    return { circle, alive: false, age: CLEAR, x: CLEAR, y: CLEAR, phase: CLEAR, radius: UNIT_RADIUS, opacity: CLEAR };
  });
  const restingFlame = flameShape({ time: STILL, seed, lean: STILL });
  const outer = flamePath(flame, restingFlame.outer, ownSpace(two.makeRadialGradient(CLEAR, GLOW_CENTER_Y, GLOW_RADIUS,
    stop(FIRST_STOP, '#fff1bd'), stop(MIDDLE_STOP, '#ffbe45'), stop(LAST_STOP, '#ff7417'))));
  outer.opacity = FLAME_OPACITY;
  const inner = flamePath(flame, restingFlame.inner, '#fff7dc');
  candle.add(body, wick, flame);

  let particles = smoke;
  let nextPuff = null;

  return {
    update(time, seconds, lean) {
      const shape = flameShape({ time, seed, lean });
      placeVertices(outer, shape.outer);
      placeVertices(inner, shape.inner);
      glow.opacity = FULL_OPACITY - GLOW_FLICKER + GLOW_FLICKER * flicker(time * GLOW_TIME_SCALE, seed + GLOW_SEED_OFFSET);

      nextPuff ??= time + Math.random() * SMOKE_INTERVAL_SPREAD_SECONDS;
      if (time >= nextPuff) {
        nextPuff = time + SMOKE_INTERVAL_MIN_SECONDS + Math.random() * SMOKE_INTERVAL_SPREAD_SECONDS;
        const [tipX, tipY] = shape.tip;
        particles.filter((particle) => !particle.alive).slice(CLEAR, PUFF_SIZE).forEach((particle, index) => {
          Object.assign(particle, {
            alive: true, age: -index * PUFF_STAGGER_SECONDS, x: tipX, y: tipY, phase: Math.random() * FULL_TURN,
          });
        });
      }
      particles = particles.map((particle) => {
        if (!particle.alive) {
          return particle;
        }
        const next = smokeStep(particle, seconds, lean);
        next.circle.translation.set(next.x, next.y);
        next.circle.scale = next.radius;
        next.circle.opacity = next.opacity;
        return next;
      });
      two.update();
    },
    destroy() {
      two.release();
      two.clear();
      svg.remove();
      const index = Two.Instances.indexOf(two);
      if (index !== NOT_FOUND) {
        Two.Instances.splice(index, ONE_INSTANCE);
      }
    },
  };
}

function TreeCandle({ x, y, personId }) {
  const ref = useRef(null);

  useEffect(() => addCandle(createCandle(ref.current, seedFrom(personId))), [personId]);

  return <g ref={ref} transform={`translate(${x},${y})`} pointerEvents="none" aria-hidden="true" />;
}

TreeCandle.propTypes = {
  x: PropTypes.number.isRequired,
  y: PropTypes.number.isRequired,
  personId: PropTypes.string.isRequired,
};

export default TreeCandle;
