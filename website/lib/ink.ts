/**
 * The break screen's ink guides, drawn the way the app draws them
 * (eyezen/UI/Break/ExerciseGuideView.swift): each exercise in a few strokes
 * inside an ensō, a brush circle that paints itself over the step, so the
 * circle is the time. Everything is worked out from the seconds elapsed.
 */

import type { ExerciseId } from "./exercises";

type Ctx = CanvasRenderingContext2D;

/** The space the guides are drawn in. */
export const INK_WIDTH = 560;
export const INK_HEIGHT = 400;

const ink = (alpha: number) => `rgba(233, 226, 214, ${alpha})`;
const jade = (alpha: number) => `rgba(156, 197, 176, ${alpha})`;
const paper = (alpha: number) => `rgba(28, 26, 23, ${alpha})`;

const MIDDLE = { x: 280, y: 196 };
const TAU = Math.PI * 2;

export const ENSO = { x: 280, y: 200, radius: 170, start: -100, sweep: 330 } as const;

/** With reduced motion, each guide holds a still moment; the ensō still fills. */
const stillMoment: Record<ExerciseId, number> = {
  "far-focus": 8,
  blink: 0,
  movements: 2,
  "near-far": 1,
  palming: 4,
  stretch: 3,
  hydrate: 1.8,
  walk: 4.2,
};

/** Draws one frame. The context is already scaled to the design space. */
export function drawGuide(ctx: Ctx, id: ExerciseId, elapsed: number, duration: number, still = false) {
  drawEnso(ctx, duration > 0 ? clamp(elapsed / duration) : 1);
  guides[id](ctx, still ? stillMoment[id] : elapsed);
}

// ---------------------------------------------------------------------------
// The ensō
// ---------------------------------------------------------------------------

/** Half the stroke's width: it presses in at the start, swells and eases, and thins towards the tail. */
function halfWidth(angle: number, weight: number) {
  const along = (angle - ENSO.start) / ENSO.sweep;
  const pressure = 0.82 + 0.18 * Math.sin(along * 9 + 1.3) + 0.04 * Math.sin(angle * 0.21);
  const taper = Math.min(1, 0.55 + along * 12) * (1 - 0.6 * along ** 3);
  return (weight * pressure * taper) / 2;
}

const onCircle = (angle: number, r: number) => ({
  x: ENSO.x + r * Math.cos((angle * Math.PI) / 180),
  y: ENSO.y + r * Math.sin((angle * Math.PI) / 180),
});

/** The brush stroke's outline, painted clockwise from just left of twelve o'clock. */
function ensoOutline(progress: number, weight: number) {
  const drawn = ENSO.sweep * clamp(progress);
  const steps = Math.max(4, Math.floor(drawn));
  const angles = Array.from({ length: steps + 1 }, (_, i) => ENSO.start + (drawn * i) / steps);
  const outer = angles.map((a) => onCircle(a, ENSO.radius + halfWidth(a, weight)));
  const inner = angles.map((a) => onCircle(a, ENSO.radius - halfWidth(a, weight))).reverse();
  return { drawn, points: [...outer, ...inner], ends: [angles[0], angles[angles.length - 1]] };
}

function drawEnso(ctx: Ctx, progress: number, weight = 8) {
  const { drawn, points, ends } = ensoOutline(progress, weight);
  if (drawn <= 0.2) return;
  // One path for the body and its rounded ends, so they don't show through each other.
  ctx.beginPath();
  points.forEach((p, i) => (i === 0 ? ctx.moveTo(p.x, p.y) : ctx.lineTo(p.x, p.y)));
  ctx.closePath();
  for (const angle of ends) {
    const p = onCircle(angle, ENSO.radius);
    const r = halfWidth(angle, weight);
    ctx.moveTo(p.x + r, p.y);
    ctx.arc(p.x, p.y, r, 0, TAU);
  }
  ctx.fillStyle = ink(0.88);
  ctx.fill();

  // A dry edge just outside, trailing a little behind.
  const dry = Math.max(0, drawn - 18);
  if (dry <= 0.2) return;
  const from = ((ENSO.start + 4) * Math.PI) / 180;
  ctx.beginPath();
  ctx.arc(ENSO.x, ENSO.y, ENSO.radius + 5, from, from + (dry * 0.94 * Math.PI) / 180);
  stroke(ctx, ink(0.22), 2);
}

/** The whole circle as an SVG path, for still pictures of a break. */
export function finishedEnsoPath(weight = 8) {
  const { points } = ensoOutline(1, weight);
  return `${points.map((p, i) => `${i ? "L" : "M"}${p.x.toFixed(1)} ${p.y.toFixed(1)}`).join("")}Z`;
}

// ---------------------------------------------------------------------------
// The guides
// ---------------------------------------------------------------------------

const guides: Record<ExerciseId, (ctx: Ctx, t: number) => void> = {
  /** A horizon draws itself, far hills settle in, mist drifts, and a jade point appears far off. */
  "far-focus": (ctx, t) => {
    const hills = clamp((t - 0.8) / 3) * 0.13;
    if (hills > 0) {
      path(ctx, [[172, 222], [212, 194], [236, 207], [268, 172], [300, 200], [324, 186], [364, 214], [388, 222]]);
      ctx.closePath();
      ctx.fillStyle = ink(hills);
      ctx.fill();
    }
    line(ctx, 150, 222, 150 + 260 * ease(t / 2.6), 222);
    stroke(ctx, ink(0.7), 2.4);

    for (const [y, width, left, reach, period, shift] of [
      [240, 280, 140, 22, 14, 0],
      [259, 200, 180, 16, 19, Math.PI],
    ]) {
      const x = left + reach * Math.sin((TAU * t) / period + shift);
      const mist = ctx.createLinearGradient(x, y, x + width, y);
      mist.addColorStop(0, ink(0));
      mist.addColorStop(0.5, ink(0.13));
      mist.addColorStop(1, ink(0));
      ctx.fillStyle = mist;
      ctx.fillRect(x, y - 6, width, 12);
    }

    const point = clamp((t - 2.4) / 1.6);
    const swell = t > 4 ? 0.5 - 0.5 * Math.cos((TAU * (t - 4)) / 5) : 0;
    if (point > 0) dot(ctx, 268, 158, 3.5 + 1.1 * swell, jade(point));
    cue(ctx, "Let your eyes rest far away", clamp(t / 1.5), 300);
  },

  /** A drop of ink that shrinks as you close your eyes, tightens, then blooms as you open wide. */
  blink: (ctx, t) => {
    const p = phase(t, 3.2);
    const r = keyframes(p, [[0, 30], [0.25, 30], [0.38, 5], [0.49, 3.5], [0.6, 5], [0.78, 44], [1, 30]]);
    glow(ctx, MIDDLE.x, MIDDLE.y - 4, r, [[0, 0.95], [0.7, 0.7], [1, 0]]);
    if (p > 0.64) {
      const ring = 44 + 64 * ease((p - 0.66) / 0.34, true);
      const opacity = p < 0.7 ? ((p - 0.64) / 0.06) * 0.5 : 0.5 * (1 - (p - 0.7) / 0.3);
      circle(ctx, MIDDLE.x, MIDDLE.y - 4, ring);
      stroke(ctx, ink(Math.max(0, opacity)), 1.5);
    }
    cue(ctx, "Close", during(p, 0.22, 0.38));
    cue(ctx, "Squeeze", during(p, 0.38, 0.58));
    cue(ctx, "Open wide", during(p, 0.58, 0.86));
  },

  /** A drop of ink loops a lying figure eight, its trail fading behind it. */
  movements: (ctx, t) => {
    const at = (time: number) => {
      const angle = (TAU * time) / 9;
      return { x: 280 + 124 * Math.sin(angle), y: 196 + 128 * Math.sin(angle) * Math.cos(angle) };
    };
    ctx.beginPath();
    for (let i = 0; i <= 120; i++) {
      const p = at((9 * i) / 120);
      if (i === 0) ctx.moveTo(p.x, p.y);
      else ctx.lineTo(p.x, p.y);
    }
    stroke(ctx, ink(0.07), 1.5);
    for (const [lag, r, opacity] of [[0.36, 3, 0.14], [0.24, 4.5, 0.24], [0.12, 6, 0.42]]) {
      const p = at(t - lag);
      dot(ctx, p.x, p.y, r, ink(opacity));
    }
    const here = at(t);
    dot(ctx, here.x, here.y, 18, jade(0.12));
    dot(ctx, here.x, here.y, 8, ink(1));
    cue(ctx, "Follow it, head still", 1);
  },

  /** A soft blot of ink, near and out of focus, tightens into a crisp point far away. */
  "near-far": (ctx, t) => {
    const p = phase(t, 8);
    const horizon = keyframes(p, [[0, 0], [0.42, 0], [0.52, 0.35], [0.9, 0.35], [1, 0]]);
    if (horizon > 0) {
      line(ctx, 176, 214, 384, 214);
      stroke(ctx, ink(horizon), 1.5);
    }
    const r = keyframes(p, [[0, 80], [0.4, 80], [0.5, 12], [0.9, 12], [1, 80]]);
    const near = keyframes(p, [[0, 0.5], [0.4, 0.5], [0.5, 0], [0.9, 0], [1, 0.5]]);
    // A gradient edge rather than a blur filter, which Safari's canvas doesn't have.
    if (near > 0.01) {
      const reach = r + 18;
      glow(ctx, 280, 198, reach, [[0, near], [Math.max(0, r - 18) / reach, near], [r / reach, near / 2], [1, 0]]);
    }
    const far = keyframes(p, [[0, 0], [0.44, 0], [0.5, 1], [0.9, 1], [0.96, 0], [1, 0]]);
    if (far > 0.01) dot(ctx, 280, 206, 3.5, jade(far));
    cue(ctx, "Near: your thumb", keyframes(p, [[0, 1], [0.38, 1], [0.42, 0], [0.96, 0], [1, 1]]));
    cue(ctx, "Far: the horizon", keyframes(p, [[0, 0], [0.44, 0], [0.48, 1], [0.9, 1], [0.94, 0], [1, 0]]));
  },

  /** A wash of ink that swells as you breathe in and settles as you breathe out. */
  palming: (ctx, t) => {
    const p = phase(t, 10);
    // A little above the middle, so the widest breath stays clear of the words.
    const y = 184;
    glow(ctx, 280, y, keyframes(p, [[0, 52], [0.4, 100], [1, 52]]), [[0, 0.32], [0.6, 0.1], [1, 0]]);
    circle(ctx, 280, y, keyframes(p, [[0, 76], [0.4, 114], [1, 76]]));
    stroke(ctx, ink(0.22), 1);
    dot(ctx, 280, y, 4, jade(0.8));
    cue(ctx, "Breathe in", keyframes(p, [[0, 1], [0.37, 1], [0.4, 0], [0.97, 0], [1, 1]]));
    cue(ctx, "Breathe out", keyframes(p, [[0, 0], [0.41, 0], [0.44, 1], [0.93, 1], [0.96, 0], [1, 0]]));
  },

  /** A stalk of bamboo grows tall, then sways one way and the other. */
  stretch: (ctx, t) => {
    const p = phase(t, 10);
    const tilt = keyframes(p, [[0, 0], [0.28, 0], [0.46, -9], [0.6, 0], [0.8, 9], [1, 0]]);
    ctx.save();
    ctx.translate(280, 300);
    ctx.rotate((tilt * Math.PI) / 180);
    ctx.translate(-280, -300);
    line(ctx, 280, 300, 280, 300 - 216 * ease(t / 2.4, true));
    stroke(ctx, ink(1), 6);
    const joints = clamp((t - 2) / 0.8);
    if (joints > 0) {
      for (const y of [250, 190, 136]) {
        line(ctx, 274, y, 286, y);
        stroke(ctx, paper(joints), 2.5, "butt");
      }
    }
    const leaves = clamp((t - 2.2) / 1.2) * 0.85;
    if (leaves > 0) {
      ctx.beginPath();
      ctx.moveTo(283, 120);
      ctx.bezierCurveTo(300, 112, 316, 100, 328, 84);
      ctx.moveTo(277, 168);
      ctx.bezierCurveTo(262, 160, 248, 150, 238, 136);
      stroke(ctx, ink(leaves), 3);
    }
    ctx.restore();
    cue(ctx, "Reach up tall", keyframes(p, [[0, 1], [0.26, 1], [0.29, 0], [0.97, 0], [1, 1]]), 328);
    cue(ctx, "Tilt your head left", during(p, 0.3, 0.58), 328);
    cue(ctx, "Now to the right", during(p, 0.62, 0.9), 328);
  },

  /** A drop falls and rings spread across still water. */
  hydrate: (ctx, t) => {
    const p = phase(t, 4);
    line(ctx, 150, 236, 410, 236);
    stroke(ctx, ink(0.22), 1.5);

    const fall = p < 0.1 ? 0 : 102 * Math.min(1, (p - 0.1) / 0.22) ** 2;
    const shown = keyframes(p, [[0, 0], [0.1, 0.9], [0.3, 0.9], [0.33, 0], [1, 0]]);
    if (shown > 0.01) {
      ctx.save();
      ctx.translate(0, fall);
      ctx.beginPath();
      ctx.moveTo(280, 96);
      ctx.bezierCurveTo(288, 110, 293, 119, 293, 127);
      ctx.arc(280, 127, 13, 0, Math.PI);
      ctx.bezierCurveTo(267, 119, 272, 110, 280, 96);
      ctx.fillStyle = ink(shown);
      ctx.fill();
      ctx.restore();
    }
    for (const [start, rx, ry, color, opacity] of [[0.32, 150, 24, ink, 0.6], [0.42, 100, 16, jade, 0.55]] as const) {
      if (p <= start) continue;
      const q = ease((p - start) / (1 - start), true);
      ctx.beginPath();
      ctx.ellipse(280, 236, 2 + (rx - 2) * q, 0.5 + (ry - 0.5) * q, 0, 0, TAU);
      stroke(ctx, color(opacity * (1 - q)), 1.4);
    }
    cue(ctx, "A few slow sips", 1);
  },

  /** Footprints appear one after another, heading off up the page. */
  walk: (ctx, t) => {
    const prints = [[200, 292], [210, 262], [243, 252], [252, 222], [286, 210], [295, 180], [329, 168], [338, 138]];
    prints.forEach(([x, y], i) => {
      const begin = i * 0.55;
      if (t < begin) return;
      const opacity = keyframes(phase(t - begin, 6), [[0, 0], [0.06, 0.85], [0.5, 0.85], [0.75, 0], [1, 0]]);
      if (opacity <= 0.01) return;
      ctx.beginPath();
      ctx.ellipse(x, y, 6, 9.5, (38 * Math.PI) / 180, 0, TAU);
      ctx.fillStyle = ink(opacity);
      ctx.fill();
    });
    cue(ctx, "Step away for a while", 1, 322);
  },
};

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function cue(ctx: Ctx, text: string, opacity: number, y = 318) {
  if (opacity <= 0.01) return;
  ctx.font = 'italic 19px ui-serif, "New York", "Iowan Old Style", Georgia, serif';
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillStyle = ink(0.78 * Math.min(1, opacity));
  ctx.fillText(text, 280, y);
}

function path(ctx: Ctx, points: number[][]) {
  ctx.beginPath();
  points.forEach(([x, y], i) => (i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y)));
}

const line = (ctx: Ctx, x1: number, y1: number, x2: number, y2: number) => path(ctx, [[x1, y1], [x2, y2]]);

function circle(ctx: Ctx, x: number, y: number, r: number) {
  ctx.beginPath();
  ctx.arc(x, y, r, 0, TAU);
}

function stroke(ctx: Ctx, color: string, width: number, cap: CanvasLineCap = "round") {
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.lineCap = cap;
  ctx.stroke();
}

function dot(ctx: Ctx, x: number, y: number, r: number, color: string) {
  circle(ctx, x, y, r);
  ctx.fillStyle = color;
  ctx.fill();
}

/** A round wash of ink, with its opacity at stops from the middle to the edge. */
function glow(ctx: Ctx, x: number, y: number, r: number, stops: [number, number][]) {
  const wash = ctx.createRadialGradient(x, y, 0, x, y, r);
  for (const [at, opacity] of stops) wash.addColorStop(at, ink(opacity));
  circle(ctx, x, y, r);
  ctx.fillStyle = wash;
  ctx.fill();
}

const clamp = (x: number) => Math.min(1, Math.max(0, x));

/** Ease in and out (or just out), from 0 to 1. */
function ease(value: number, out = false) {
  const x = clamp(value);
  if (out) return 1 - (1 - x) ** 3;
  return x < 0.5 ? 4 * x ** 3 : 1 - (-2 * x + 2) ** 3 / 2;
}

/** Where `t` is in a repeating cycle, from 0 to 1. */
function phase(t: number, cycle: number) {
  const p = (t % cycle) / cycle;
  return p < 0 ? p + 1 : p;
}

/** The value at `p` along keyframes, eased in and out between each pair. */
function keyframes(p: number, frames: [number, number][]) {
  if (p <= frames[0][0]) return frames[0][1];
  for (let i = 1; i < frames.length; i++) {
    const [a, from] = frames[i - 1];
    const [b, to] = frames[i];
    if (p <= b) return from + (to - from) * ease(b > a ? (p - a) / (b - a) : 1);
  }
  return frames[frames.length - 1][1];
}

/** Fully shown from `start` to `end`, fading in and out either side. */
const during = (p: number, start: number, end: number, fade = 0.04) =>
  keyframes(p, [[0, 0], [start, 0], [start + fade, 1], [end - fade, 1], [end, 0], [1, 0]]);
