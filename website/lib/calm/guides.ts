import { clamp, ease, type Field } from "@/lib/dots/field";
import type { ExerciseId } from "@/lib/exercises";

/**
 * Calmer exercise guides. No ring, long eased turns, one accent. Every shape is drawn by
 * dot size alone: a cell's size follows its distance from the shape's edge, so a shape
 * that moves a little only makes nearby dots a little bigger or smaller.
 */

export type Look = {
  ground: string;
  text: string;
  /** The figure, a quieter tone, a very quiet one, and the one accent. */
  ink: string;
  soft: string;
  faint: string;
  accent: string;
};

const dark: Look = { ground: "#17211c", text: "#fff9ec", ink: "#fff9ec", soft: "#8a978f", faint: "#3a4a42", accent: "#ffdc3d" };
const pale: Look = { ground: "#dfe9ff", text: "#17211c", ink: "#17211c", soft: "#7f92b3", faint: "#bbd4ff", accent: "#119149" };
const water: Look = { ...dark, accent: "#bbd4ff" };

type Tone = "ink" | "soft" | "faint" | "accent";

/** A picture to draw into: units are shares of its height, x to the right and y down, 0,0 in the middle. */
type Canvas = {
  /** Cells to a unit. */
  u: number;
  each: (fn: (px: number, py: number, x: number, y: number) => void) => void;
  dot: (x: number, y: number, size: number, tone: Tone) => void;
};

type Guide = {
  look: Look;
  seconds: number;
  /** Runs to the card's edges instead of fading out before them. */
  wide?: boolean;
  /** A moment that shows the idea, for reduced motion. */
  still: number;
  cue: (t: number) => string;
  draw: (c: Canvas, t: number) => void;
};

/** A cell's share of size for a signed distance in cells, negative inside. */
const cover = (d: number) => clamp(0.5 - d);
const wave = (x: number) => 0.5 - 0.5 * Math.cos(Math.PI * clamp(x));

/** The value at `p` along keyframes, each pair joined by a long rounded turn. */
function keys(p: number, frames: [at: number, value: number][]) {
  if (p <= frames[0][0]) return frames[0][1];
  for (let i = 1; i < frames.length; i++) {
    const [a, from] = frames[i - 1];
    const [b, to] = frames[i];
    if (p <= b) return from + (to - from) * wave((p - a) / (b - a));
  }
  return frames[frames.length - 1][1];
}

const cycle = (t: number, length: number) => (t % length) / length;

/** How far a point is from a line between two others, in units. */
function line(ax: number, ay: number, bx: number, by: number, px: number, py: number) {
  const [vx, vy] = [bx - ax, by - ay];
  const along = clamp(((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy || 1));
  return Math.hypot(px - ax - along * vx, py - ay - along * vy);
}

const cueAt = (list: [from: number, words: string][]) => (t: number) => {
  let words = list[0][1];
  for (const [from, w] of list) if (t >= from) words = w;
  return words;
};

// ---------------------------------------------------------------------------

/** Far off: two ridges and a sun that sinks a little as you look. Only the sun moves. */
const farFocus: Guide = {
  look: dark,
  wide: true,
  seconds: 20,
  still: 8,
  cue: cueAt([[0, "Find something far away"], [7, "Let your eyes rest on it"], [14, "Soft eyes, slow breath"]]),
  draw(c, t) {
    const sunY = -0.5 + 0.34 * ease(t / 20);
    c.each((px, py, x, y) => {
      const far = 0.02 + 0.09 * Math.sin(px * 2.3 + 0.6) + 0.04 * Math.sin(px * 5.1);
      const near = 0.5 + 0.11 * Math.sin(px * 1.6 + 2.1) + 0.04 * Math.sin(px * 3.7);
      const sun = (Math.hypot(px - 0.45, py - sunY) - 0.2) * c.u;
      const behind = (py - far) * c.u;
      // The sun is cut by the far ridge.
      const sunSize = cover(Math.max(sun, behind));
      if (sunSize > 0.04) return c.dot(x, y, sunSize * 0.9, "accent");
      const nearSize = cover((near - py) * c.u);
      // Both ridges thin out towards the ground.
      if (nearSize > 0.04) return c.dot(x, y, nearSize * 0.86 * (1 - ease((py - near) / 0.55)), "faint");
      if (behind > -0.5) c.dot(x, y, cover(-behind) * (0.7 - 0.4 * ease((py - far) / 0.4)), "soft");
    });
  },
};

/** An eye: open, close, squeeze, open wide. Two seconds each, fifteen in the thirty. */
const blink: Guide = {
  look: pale,
  seconds: 30,
  still: 0.1,
  cue: () => "Close, squeeze, open wide",
  draw(c, t) {
    const p = cycle(t, 2);
    const open = keys(p, [[0, 1], [0.14, 1], [0.38, 0], [0.68, 0], [0.9, 1.18], [1, 1]]);
    const squeeze = keys(p, [[0, 0], [0.4, 0], [0.52, 1], [0.64, 1], [0.76, 0], [1, 0]]);
    const half = 0.88 - 0.1 * squeeze;
    const shut = 1 - Math.min(1, open);
    const shape = (px: number) => Math.max(0, 1 - (px / half) ** 2) ** 0.78;
    // The two lids at a place across the eye: they meet in a gentle curve when shut.
    const middle = (px: number) => 0.06 + (0.1 * shut + 0.03 * squeeze) * shape(px);
    const upper = (px: number) => middle(px) - 0.56 * open * shape(px) * 0.62;
    const lower = (px: number) => middle(px) + 0.56 * open * shape(px) * 0.38;
    // Distance from an edge, in cells, allowing for how steep it is.
    const edge = (f: (px: number) => number, px: number, py: number) => {
      const slope = (f(px + 0.01) - f(px - 0.01)) / 0.02;
      return ((py - f(px)) * c.u) / Math.hypot(1, slope);
    };
    const lid = 0.7 + 0.5 * squeeze + 0.4 * shut;
    c.each((px, py, x, y) => {
      if (Math.abs(px) > half) return;
      const hi = edge(upper, px, py);
      const lo = edge(lower, px, py);
      const stroke = cover(Math.min(Math.abs(hi), Math.abs(lo)) - lid);
      const inside = cover(Math.max(-hi, lo));
      const centre = Math.hypot(px, py - 0.06);
      const iris = cover((centre - 0.26) * c.u);
      const pupil = cover((centre - 0.1) * c.u);
      if (stroke > 0.04) return c.dot(x, y, stroke * 0.92, "ink");
      if (inside > 0.04 && pupil > 0.04) return c.dot(x, y, Math.min(inside, pupil) * 0.9, "ink");
      if (inside > 0.04 && iris > 0.04) return c.dot(x, y, Math.min(inside, iris) * 0.9, "accent");
      if (inside > 0.04) c.dot(x, y, inside * 0.34, "faint");
    });
  },
};

const STATIONS: [number, number][] = [[0, 0], [-0.9, 0], [0.9, 0], [0, -0.62], [0, 0.62], [-0.78, -0.55], [0.78, 0.55], [0.78, -0.55], [-0.78, 0.55]];
/** Centre, left, right, centre, up, down, centre, then across both ways and home. */
const ROUTE = [0, 1, 2, 0, 3, 4, 0, 5, 6, 7, 8, 0];
const LEG = 2.1;
const GLIDE = 1.6;

/** One soft dot glides between six stations. */
const movements: Guide = {
  look: dark,
  seconds: 24,
  still: 3.4,
  cue: cueAt([[0, "Head still, eyes follow the dot"], [2, "Left, then right"], [6.3, "Up, then down"], [12.6, "Across, both ways"], [21, "And rest"]]),
  draw(c, t) {
    const leg = Math.min(ROUTE.length - 2, Math.floor(t / LEG));
    const k = wave((t - leg * LEG) / GLIDE);
    const [ax, ay] = STATIONS[ROUTE[leg]];
    const [bx, by] = STATIONS[ROUTE[leg + 1]];
    const [dx, dy] = [ax + (bx - ax) * k, ay + (by - ay) * k];
    c.each((px, py, x, y) => {
      const here = cover((Math.hypot(px - dx, py - dy) - 0.085) * c.u);
      if (here > 0.04) return c.dot(x, y, here * 0.95, "accent");
      for (const [sx, sy] of STATIONS) if (Math.abs(px - sx) < 0.05 && Math.abs(py - sy) < 0.05) return c.dot(x, y, 0.34, "faint");
    });
  },
};

/** A big soft disc close up that becomes one small point on the horizon, and back. */
const nearFar: Guide = {
  look: pale,
  seconds: 24,
  still: 1,
  cue: (t) => {
    const p = cycle(t, 8);
    return p < 0.42 || p >= 0.92 ? "Near: your thumb" : "Far: the horizon";
  },
  draw(c, t) {
    const p = cycle(t, 8);
    const r = keys(p, [[0, 0.6], [0.35, 0.6], [0.5, 0.09], [0.85, 0.09], [1, 0.6]]);
    const cy = keys(p, [[0, -0.05], [0.35, -0.05], [0.5, 0.2], [0.85, 0.2], [1, -0.05]]);
    const horizon = keys(p, [[0, 0], [0.4, 0], [0.52, 1], [0.84, 1], [0.97, 0], [1, 0]]);
    const blur = clamp((r - 0.12) / 0.5);
    c.each((px, py, x, y) => {
      const away = Math.hypot(px, py - cy);
      const disc = cover((away - r) * c.u);
      if (disc > 0.04) return c.dot(x, y, disc * 0.9 * (1 - 0.72 * blur * (away / r) ** 1.5), "accent");
      if (horizon > 0.02 && Math.abs(py - 0.28) * c.u < 0.5 && Math.abs(px) < 1) c.dot(x, y, 0.4 * horizon * (1 - ease((Math.abs(px) - 0.5) / 0.5) * 0.8), "soft");
    });
  },
};

/** A warm disc of halftone that swells as you breathe in and settles as you breathe out. */
const palming: Guide = {
  look: dark,
  seconds: 30,
  still: 3.6,
  cue: (t) => (cycle(t, 10) < 0.4 ? "Breathe in" : "Breathe out"),
  draw(c, t) {
    const p = cycle(t, 10);
    const r = p < 0.4 ? 0.48 + 0.44 * wave(p / 0.4) : 0.92 - 0.44 * wave((p - 0.4) / 0.6);
    const core = 0.1 + 0.05 * ((r - 0.48) / 0.44);
    c.each((px, py, x, y) => {
      const away = Math.hypot(px, py);
      const body = cover((away - r) * c.u) * (0.16 + 0.7 * (1 - away / r) ** 1.2);
      const sun = cover((away - core) * c.u);
      if (sun > 0.04 || body > 0.04) {
        c.dot(x, y, body * (1 - sun), "soft");
        if (sun > 0.04) c.dot(x, y, sun * 0.92, "accent");
      }
    });
  },
};

/** Someone reaching up tall, leaning a little each way, and settling. Legs stay put. */
const stretch: Guide = {
  look: pale,
  seconds: 60,
  still: 4.4,
  cue: (t) => {
    const p = cycle(t, 12);
    return p < 0.2 ? "Reach up tall" : p < 0.44 ? "Lean gently left" : p < 0.78 ? "Now to the right" : "Arms down, breathe";
  },
  draw(c, t) {
    const p = cycle(t, 12);
    const reach = keys(p, [[0, 0], [0.2, 1], [0.8, 1], [1, 0]]);
    const lean = (keys(p, [[0, 0], [0.26, 0], [0.37, -1], [0.45, -1], [0.62, 1], [0.7, 1], [0.8, 0], [1, 0]]) * 14 * Math.PI) / 180;
    const hipY = 0.08;
    const [sin, cos] = [Math.sin(-lean), Math.cos(-lean)];
    c.each((px, py, x, y) => {
      let best = 9;
      let hand = 9;
      // Legs, which don't move.
      for (const s of [-1, 1]) best = Math.min(best, line(s * 0.08, hipY + 0.06, s * 0.2, 0.92, px, py) - 0.062);
      // Everything above the hips leans together: turn the cell back instead.
      const [hx, hy] = [px, py - hipY];
      const [ux, uy] = [hx * cos - hy * sin, hx * sin + hy * cos + hipY];
      best = Math.min(best, line(0, -0.26, 0, hipY, ux, uy) - 0.14, Math.hypot(ux, uy + 0.58) - 0.13);
      for (const s of [-1, 1]) {
        const elbow: [number, number] = [s * (0.3 + 0.08 * reach), -0.06 - 0.5 * reach];
        const wrist: [number, number] = [s * (0.32 - 0.06 * reach), 0.2 - 1.1 * reach];
        best = Math.min(best, line(s * 0.15, -0.31, elbow[0], elbow[1], ux, uy) - 0.055, line(elbow[0], elbow[1], wrist[0], wrist[1], ux, uy) - 0.05);
        hand = Math.min(hand, Math.hypot(ux - wrist[0], uy - wrist[1]) - 0.075);
      }
      const palm = cover(hand * c.u);
      if (palm > 0.04) return c.dot(x, y, palm * 0.92, "accent");
      const body = cover(best * c.u);
      if (body > 0.04) c.dot(x, y, body * 0.92, "ink");
    });
  },
};

/** A glass that empties a sip at a time, then fills slowly. The surface stays flat. */
const hydrate: Guide = {
  look: water,
  seconds: 60,
  still: 5,
  cue: (t) => (cycle(t, 12) < 0.74 ? "A few slow sips" : "Fill it up again"),
  draw(c, t) {
    const level = keys(cycle(t, 12), [[0, -0.5], [0.1, -0.5], [0.2, -0.3], [0.3, -0.3], [0.4, -0.08], [0.5, -0.08], [0.6, 0.14], [0.74, 0.14], [0.95, -0.5], [1, -0.5]]);
    const half = (py: number) => 0.4 - 0.1 * ((py + 0.85) / 1.7);
    c.each((px, py, x, y) => {
      if (py < -0.9 || py > 0.92) return;
      const wall = Math.min(Math.abs(Math.abs(px) - half(py)), Math.abs(py - 0.86) + (Math.abs(px) < half(py) ? 0 : 9)) - 0.022;
      const rim = py < 0.86 || Math.abs(px) < half(py) + 0.02 ? cover(wall * c.u) : 0;
      if (rim > 0.04) return c.dot(x, y, rim * 0.9, "ink");
      if (Math.abs(px) < half(py) - 0.045 && py < 0.82) {
        const wet = cover((level - py) * c.u);
        if (wet > 0.04) c.dot(x, y, wet * 0.84, "accent");
      }
    });
  },
};

const STEPS = 7;
const PACE = 2.1;
const WALK = 20;

/** Footprints that come up one at a time along a path to a low sun. */
const walk: Guide = {
  look: dark,
  seconds: 60,
  still: 11,
  cue: (t) => (t % WALK < 11 ? "Step away from your desk" : "Daylight and distance help your eyes"),
  draw(c, t) {
    const q = t % WALK;
    const fade = 1 - wave((q - 17) / 2.5);
    const steps = Array.from({ length: STEPS }, (_, i) => {
      const along = i / (STEPS - 1);
      const side = i % 2 === 0 ? -1 : 1;
      const x = -0.72 + 1.3 * along + side * 0.045;
      const y = 0.72 - 1.3 * along + side * 0.075;
      return { x, y, grown: wave((q - 1.2 - i * PACE) / 1.6) * fade };
    });
    const sun = (0.05 + 0.06 * clamp(q / (1.2 + STEPS * PACE))) * fade + 0.02;
    const angle = (-48 * Math.PI) / 180;
    const [sin, cos] = [Math.sin(angle), Math.cos(angle)];
    c.each((px, py, x, y) => {
      const s = cover((Math.hypot(px - 0.66, py + 0.72) - sun) * c.u);
      if (s > 0.04) return c.dot(x, y, s * 0.9, "accent");
      for (const f of steps) {
        if (f.grown < 0.03 || Math.abs(px - f.x) > 0.2 || Math.abs(py - f.y) > 0.2) continue;
        const [dx, dy] = [px - f.x, py - f.y];
        const [ux, uy] = [dx * cos - dy * sin, dx * sin + dy * cos];
        const sole = (Math.hypot(ux / 0.07, (uy + 0.02) / 0.105) - 1) * 0.07;
        const heel = (Math.hypot(ux / 0.045, (uy - 0.12) / 0.05) - 1) * 0.045;
        const size = cover(Math.min(sole, heel) * c.u) * 0.9 * f.grown;
        if (size > 0.04) return c.dot(x, y, size, "ink");
      }
    });
  },
};

export const calmGuides: Record<ExerciseId, Guide> = {
  "far-focus": farFocus,
  blink,
  movements,
  "near-far": nearFar,
  palming,
  stretch,
  hydrate,
  walk,
};

export type Tones = Record<Tone, string>;
/** The figure's inks on a scene, for dark and light grounds. */
export const onDark: Tones = { ink: dark.ink, soft: dark.soft, faint: dark.faint, accent: dark.accent };
export const onLight: Tones = { ink: pale.ink, soft: "#5f7396", faint: "#9db6de", accent: pale.accent };

/** Draws a guide's figure around a centre, in cells. `unit` is how many cells its size of 1 is. */
export function drawFigure(f: Field, id: ExerciseId, t: number, centre: { x: number; y: number }, unit: number, tones: Tones, dim: number) {
  const guide = calmGuides[id];
  const [cx, cy] = [centre.x, centre.y];
  const canvas: Canvas = {
    u: unit,
    each(fn) {
      const w = guide.wide ? f.columns : Math.ceil(unit * 1.4);
      for (let y = Math.max(0, Math.floor(cy - unit * 1.12)); y < Math.min(f.rows, Math.ceil(cy + unit * 1.12)); y++)
        for (let x = Math.max(0, Math.floor(cx - w)); x < Math.min(f.columns, Math.ceil(cx + w)); x++) fn((x + 0.5 - cx) / unit, (y + 0.5 - cy) / unit, x, y);
    },
    dot(x, y, size, tone) {
      // Quieter towards the sides, so a picture never ends in a hard edge.
      const side = guide.wide ? 1 : ease((1.38 - Math.abs((x + 0.5 - cx) / unit)) / 0.35);
      f.dot(x, y, size * side * dim, tones[tone]);
    },
  };
  guide.draw(canvas, t);
}
