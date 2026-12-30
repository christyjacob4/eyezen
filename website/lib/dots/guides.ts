/**
 * The break screen's exercises, acted out on a dot display 44 dots by 34, the
 * way the app draws them (eyezen/UI/Break/ExerciseGuideView.swift). Each is a
 * function from a dot's place and the time to its ink and size.
 */

import type { ExerciseId } from "@/lib/exercises";

export const GUIDE_COLUMNS = 44;
export const GUIDE_ROWS = 34;

/** Dark on the day's sky, the bright one, and the light one. */
export type GuideInk = "main" | "accent" | "soft";
type Spot = [ink: GuideInk, size: number] | null;

const TAU = Math.PI * 2;
const X = 21.5;
const Y = 16.5;

export function guideSpot(id: ExerciseId, x: number, y: number, t: number): Spot {
  return guides[id](x, y, t);
}

/** With reduced motion, each guide holds a still moment; the ring still counts down. */
export const stillMoment: Record<ExerciseId, number> = {
  "far-focus": 6,
  blink: 0,
  movements: 2,
  "near-far": 1,
  palming: 3.4,
  stretch: 2.6,
  hydrate: 1,
  walk: 4.2,
};

/** What to do this second, for the guides that lead you through something. */
export function guideCue(id: ExerciseId, t: number): string | null {
  switch (id) {
    case "far-focus":
      return null;
    case "blink": {
      const p = phase(t, BLINK);
      return p < 0.24 ? "Open" : p < 0.4 ? "Close" : p < 0.6 ? "Squeeze" : "Open wide";
    }
    case "movements":
      return "Head still";
    case "near-far": {
      const p = phase(t, 8);
      return p < 0.43 || p > 0.95 ? "Near: your thumb" : "Far: the horizon";
    }
    case "palming":
      return phase(t, 10) < 0.4 ? "Breathe in" : "Breathe out";
    case "stretch": {
      const p = phase(t, 10);
      return p < 0.3 ? "Reach up tall" : p < 0.6 ? "Lean left" : p < 0.9 ? "Now right" : "And back";
    }
    case "hydrate":
      return "A few slow sips";
    case "walk":
      return "Step away for a while";
  }
}

const BLINK = 3.2;

const guides: Record<ExerciseId, (x: number, y: number, t: number) => Spot> = {
  /** Hills, a pine and a sun that sinks a little as you look. */
  "far-focus": (gx, gy, t) => {
    const x = gx - 3;
    const y = gy - 4;
    const sunk = Math.min(1, t / 24) * 6;
    if (x < 0 || x >= 38 || y >= 26) return null;
    const far = 15 + Math.sin(x * 0.24 + 0.6) * 2.4 - Math.cos(x * 0.11) * 1.5;
    const near = 20.5 - Math.sin(x * 0.13 + 1.1) * 2.6;
    const trunk = Math.abs(x - 8);
    const tier = y >= 6 && y <= 18 ? ((y - 6) % 4) + 0.6 + Math.floor((y - 6) / 4) * 0.7 : -1;
    if (trunk <= tier || (trunk < 1 && y > 17 && y < 22) || y >= near) return ["main", 1];
    if (y >= far) return [(x + y) % 2 === 0 ? "soft" : "main", 1];
    if (Math.hypot(x - 26.5, y - 6.5 - sunk) < 5.6) return ["accent", 1];
    const drift = Math.floor(t / 2.2);
    for (const [cx, cy, wide] of [[15, 2, 3], [33, 7, 2]]) {
      const dx = (x - cx - drift + 19) % 38;
      const along = Math.abs((dx < 0 ? dx + 38 : dx) - 19);
      if ((y === cy && along < wide - 1) || (y === cy + 1 && along < wide)) return ["soft", 1];
    }
    return null;
  },

  /** An eye that closes, squeezes and opens wide. */
  blink: (x, y, t) => {
    const p = phase(t, BLINK);
    const lid = keyframes(p, [[0, 0], [0.24, 0], [0.38, 1], [0.6, 1], [0.74, -0.1], [1, 0]]);
    const squeeze = keyframes(p, [[0, 0], [0.4, 0], [0.48, 1], [0.56, 1], [0.62, 0], [1, 0]]);
    const dx = (x - X) / (20.6 - 3 * squeeze);
    if (Math.abs(dx) > 1) return null;
    const reach = 12.4 * (1 - dx * dx) ** 0.72;
    const low = Y + reach * (1 - 0.45 * Math.max(0, lid));
    const high = Y - reach + Math.max(-0.1, lid) * (low - Y + reach - 1.2);
    if (lid > 0.93) {
      // Shut: a curved line, and lashes under it.
      if (Math.abs(y - low) < 0.95 + 0.4 * squeeze) return ["main", 1];
      if (y <= low || y >= low + 3.6) return null;
      const splay = 1 + (y - low) * 0.03;
      return [-0.62, -0.31, 0, 0.31, 0.62].some((lash) => Math.abs(dx - lash * splay) < 0.028) ? ["main", 1] : null;
    }
    if (y < high - 0.5 || y > low + 0.5) return null;
    if (y < high + 1.15 || y > low - 1.15 || Math.abs(dx) > 0.965) return ["main", 1];
    const away = Math.hypot(x - X, y - Y);
    if (away < 2.9) return ["accent", 1];
    return [away < 8.3 ? "main" : "soft", 1];
  },

  /** A dot looping a lying figure eight, with a fading tail and the path in small dots. */
  movements: (x, y, t) => {
    const here = eight((TAU * t) / 9);
    const away = Math.hypot(x - here.x, y - here.y);
    if (away < 3.4) return ["accent", Math.min(1, 1.5 - away / 3.4)];
    for (const [lag, r] of [[0.22, 2.2], [0.42, 1.7], [0.62, 1.2]]) {
      const past = eight((TAU * (t - lag)) / 9);
      if (Math.hypot(x - past.x, y - past.y) < r) return ["main", 0.8 - 0.8 * lag];
    }
    return onPath.has(x + y * 100) ? ["main", 0.34] : null;
  },

  /** A big soft disc, close up, that shrinks to one bright dot on the horizon and comes back. */
  "near-far": (x, y, t) => {
    const p = phase(t, 8);
    const r = keyframes(p, [[0, 14], [0.38, 14], [0.5, 1.7], [0.9, 1.7], [1, 14]]);
    const cy = keyframes(p, [[0, 16.5], [0.38, 16.5], [0.5, 18], [0.9, 18], [1, 16.5]]);
    const away = Math.hypot(x - X, y - cy);
    if (away <= r) {
      // Out of focus up close: the dots shrink towards the edge.
      const near = (r - 1.7) / 12.3;
      return [r < 4 ? "accent" : "main", 1 - near * 0.75 * (away / r) ** 1.6];
    }
    const horizon = keyframes(p, [[0, 0], [0.44, 0], [0.54, 1], [0.88, 1], [0.96, 0], [1, 0]]);
    return y === 21 && horizon > 0.05 ? ["main", 0.42 * horizon] : null;
  },

  /** A disc of halftone that swells as you breathe in and settles as you breathe out. */
  palming: (x, y, t) => {
    const r = keyframes(phase(t, 10), [[0, 7], [0.4, 16.4], [1, 7]]);
    const away = Math.hypot(x - X, y - Y);
    if (away >= r) return null;
    return away < 1.8 ? ["accent", 1] : ["soft", Math.min(1, 0.2 + 1.25 * (1 - away / r))];
  },

  /** Someone reaching up, then leaning one way and the other. */
  stretch: (x, y, t) => {
    const p = phase(t, 10);
    const reach = keyframes(p, [[0, 0], [0.18, 1], [0.92, 1], [1, 0]]);
    const lean = (keyframes(p, [[0, 0], [0.3, 0], [0.42, -1], [0.54, -1], [0.72, 1], [0.84, 1], [0.95, 0], [1, 0]]) * 15 * Math.PI) / 180;
    // Legs stay put.
    for (const side of [-1, 1]) {
      if (near(X + side * 1.4, 21.5, X + side * 4, 32.4, x, y) < 1.25 || (y > 31.6 && y < 33 && Math.abs(x - X - side * 5) < 1.7)) return ["main", 1];
    }
    // Everything above the hips leans together.
    const hx = x - X;
    const hy = y - 21.5;
    const ux = X + hx * Math.cos(-lean) - hy * Math.sin(-lean);
    const uy = 21.5 + hx * Math.sin(-lean) + hy * Math.cos(-lean);
    if (Math.hypot(ux - X, uy - 8.2) < 2.9 || near(X, 13.6, X, 21.5, ux, uy) < 2.3) return ["main", 1];
    for (const side of [-1, 1]) {
      const arm = ((75 - 137 * reach) * Math.PI) / 180;
      const ex = X + side * (3 + 5.4 * Math.cos(arm));
      const ey = 13 + 5.4 * Math.sin(arm);
      const hand = ((75 - 157 * reach) * Math.PI) / 180;
      const gx = ex + side * 5.2 * Math.cos(hand);
      const gy = ey + 5.2 * Math.sin(hand);
      if (Math.hypot(ux - gx, uy - gy) < 1.25) return ["accent", 1];
      if (near(X + side * 2, 13, ex, ey, ux, uy) < 1.1 || near(ex, ey, gx, gy, ux, uy) < 1.05) return ["main", 1];
    }
    return null;
  },

  /** A glass that empties a sip at a time, then fills again. */
  hydrate: (x, y, t) => {
    if (y < 3 || y > 31) return null;
    const half = 10.5 - ((y - 3) / 28) * 3.4;
    const across = Math.abs(x - X);
    if (across > half) return null;
    if (across > half - 1.35 || y > 29.6) return ["main", 1];
    const level = keyframes(phase(t, 12), [[0, 7], [0.1, 7], [0.18, 11], [0.3, 11], [0.38, 15.5], [0.5, 15.5], [0.58, 20], [0.78, 20], [0.94, 7], [1, 7]]);
    const surface = level + Math.sin(x * 0.7 + t * 2.4) * 0.55;
    return y >= surface && across < half - 2.2 ? ["soft", y < surface + 1 ? 0.8 : 1] : null;
  },

  /** Footprints, one after another, heading off up the hill. */
  walk: (x, y, t) => {
    for (let step = 0; step < 7; step++) {
      // The first is already down when the exercise starts.
      const begin = step * 0.6 - 0.4;
      const shown = keyframes(phase(t - begin, 7), [[0, 0], [0.05, 1], [0.6, 1], [0.8, 0], [1, 0]]);
      if (t < begin || shown <= 0.05) continue;
      const left = step % 2 === 0;
      const dx = x - (8 + step * 4.6 + (left ? -1.6 : 1.6));
      const dy = y - (29 - step * 3.9 + (left ? -1.4 : 1.8));
      // Turned to point the way you're walking.
      const angle = (-48 * Math.PI) / 180;
      const ux = dx * Math.cos(angle) - dy * Math.sin(angle);
      const uy = dx * Math.sin(angle) + dy * Math.cos(angle);
      if (Math.hypot(ux / 1.65, (uy + 1) / 2.4) < 1 || Math.hypot(ux / 1.15, (uy - 3.1) / 1.2) < 1) return ["main", shown];
    }
    return null;
  },
};

const eight = (angle: number) => ({ x: X + 18 * Math.sin(angle), y: Y + 21 * Math.sin(angle) * Math.cos(angle) });

const onPath = new Set(
  Array.from({ length: 400 }, (_, i) => {
    const p = eight((TAU * i) / 400);
    return Math.round(p.x) + Math.round(p.y) * 100;
  }),
);

/** How far a point is from the line between two others. */
function near(ax: number, ay: number, bx: number, by: number, px: number, py: number) {
  const vx = bx - ax;
  const vy = by - ay;
  const along = Math.min(1, Math.max(0, ((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy)));
  return Math.hypot(px - ax - along * vx, py - ay - along * vy);
}

/** Where `t` is in a repeating cycle, from 0 to 1. */
function phase(t: number, cycle: number) {
  const p = (t % cycle) / cycle;
  return p < 0 ? p + 1 : p;
}

/** The value at `p` along keyframes, eased in and out between each pair. */
function keyframes(p: number, frames: [at: number, value: number][]) {
  if (p <= frames[0][0]) return frames[0][1];
  for (let i = 1; i < frames.length; i++) {
    const [a, from] = frames[i - 1];
    const [b, to] = frames[i];
    if (p > b) continue;
    const x = b > a ? (p - a) / (b - a) : 1;
    return from + (to - from) * (x < 0.5 ? 4 * x ** 3 : 1 - (-2 * x + 2) ** 3 / 2);
  }
  return frames[frames.length - 1][1];
}
