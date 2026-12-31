import { clamp, hash, INK, noise, ridge } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

/** A flat shade between two inks, in a few steps so the canvas keeps a short list of colours. */
const mix = (a: string, b: string, t: number, steps = 5) => {
  const k = Math.round(clamp(t) * steps) / steps;
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

const STAR = mix(INK.ink, INK.cream, 0.75);
const WATER = mix(INK.ink, INK.deep, 0.75);

/** Where each curtain hangs across the width, how wide, how high its hem is and how tall it is, all as shares of the screen, and how pink. */
const CURTAINS = [
  { at: 0.25, half: 0.22, hem: 0.47, tall: 0.52, pink: 0.75, seed: 3 },
  { at: 0.55, half: 0.28, hem: 0.41, tall: 0.5, pink: 0.35, seed: 11 },
  { at: 0.83, half: 0.18, hem: 0.48, tall: 0.46, pink: 0.9, seed: 19 },
];

const PINK = "#f0709f";
const VIOLET = "#a878ee";
const BLUE = "#5a90f5";
/** How far a curtain's fringe hangs below its hem, as a share of its height. */
const FRINGE = 0.16;
/** How finely a curtain's height, and how pink it is, are cut up, so the canvas keeps a short list of colours. */
const HEIGHTS = 24;
const HUES = 4;
/** The colours up a curtain, by how pink that stretch of it is: a pink fringe under the hem, green, blue, and then violet and pink at the top. */
const SHADES = Array.from({ length: HUES + 1 }, (_, h) =>
  Array.from({ length: HEIGHTS + 1 }, (_, j) => {
    const [v, pink] = [(j / HEIGHTS) * (1 + FRINGE) - FRINGE, h / HUES];
    if (v < 0) return mix(VIOLET, PINK, 0.4 + pink, 64);
    if (v < 0.2) return INK.leaf;
    if (v < 0.36) return mix(INK.leaf, BLUE, (v - 0.2) / 0.16, 64);
    // The pinker it is, the sooner the blue gives way.
    const up = ((v - 0.36) / 0.3) * (0.2 + 1.5 * pink);
    return up < 0.5 ? mix(BLUE, VIOLET, up * 2, 64) : mix(VIOLET, PINK, up * 2 - 1, 64);
  }),
);
/** `v` is the height up the curtain: below 0 is the fringe, and 1 is the top. */
const shade = (v: number, pink: number) => SHADES[Math.round(pink * HUES)][Math.round(clamp((v + FRINGE) / (1 + FRINGE)) * HEIGHTS)];

// One slice of each curtain per column, worked out once a frame.
let width = 0;
let env = new Float32Array(0);
let hem = new Float32Array(0);
let tall = new Float32Array(0);
let ray = new Float32Array(0);
let pink = new Float32Array(0);
let hill = new Float32Array(0);

export const aurora: BreakIdea = {
  id: "aurora",
  name: "Northern lights",
  idea: "Tall curtains of green, blue and pink light fold slowly over dark hills and a still lake.",
  ground: "#17211c",
  text: "#fff9ec",
  words: "lower",
  loop: "aurora",
  tone: "tone-air",
  draw(f, m) {
    const { columns, rows, time, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;

    if (width !== columns) {
      width = columns;
      env = new Float32Array(columns * CURTAINS.length);
      hem = new Float32Array(columns * CURTAINS.length);
      tall = new Float32Array(columns * CURTAINS.length);
      ray = new Float32Array(columns * CURTAINS.length);
      pink = new Float32Array(columns * CURTAINS.length);
      hill = new Float32Array(columns);
    }
    const t = m.t;
    const horizon = rows * 0.6;

    // The hills: low, a little higher towards the edges.
    for (let x = 0; x < columns; x++) {
      const edge = Math.abs(x / columns - 0.5) * 2;
      hill[x] = horizon - rows * (0.004 + 0.13 * Math.max(0, ridge(x * 0.045, 5) - 0.3) + 0.07 * edge * edge);
    }

    // The curtains: where each one is, how high its hem hangs, how tall it stands, and how bright and how pink each ray is.
    for (let k = 0; k < CURTAINS.length; k++) {
      const c = CURTAINS[k];
      const centre = columns * (c.at + 0.05 * Math.sin(t * 0.02 * (1 + k * 0.3) + k * 2));
      const half = columns * c.half;
      const breath = 0.82 + 0.18 * Math.sin(t * 0.07 + k * 2.1);
      for (let x = 0; x < columns; x++) {
        const i = k * columns + x;
        const away = Math.abs(x - centre) / half;
        const e = away < 1 ? 1 - away * away : 0;
        env[i] = e * e * breath;
        if (e <= 0) continue;
        hem[i] = rows * c.hem + rows * 0.08 * Math.sin(x * 0.045 + t * 0.05 + k * 1.7) + rows * 0.03 * Math.sin(x * 0.11 - t * 0.04 + k) + (x - centre) * 0.1;
        tall[i] = rows * c.tall * (0.8 + 0.4 * noise(x * 0.04 + t * 0.025, c.seed + 7));
        ray[i] = clamp((noise(x * 0.6 - t * 0.12 + c.seed * 13, c.seed) - 0.2) / 0.7) ** 1.3;
        pink[i] = clamp(c.pink + (noise(x * 0.05 + t * 0.04, c.seed + 31) - 0.5) * 0.9);
      }
    }

    // The sky, with the lake's copy below the horizon.
    const lakeDeep = rows - horizon;
    for (let x = 0; x < columns; x++) {
      const top = hill[x];
      for (let y = 0; y < rows; y++) {
        const lake = y >= horizon;
        // The row of sky this cell shows: itself, or its mirror image across the horizon.
        const sy = lake ? horizon - (y - horizon) * 1.4 : y;
        if (sy < 0) continue;
        if (!lake && y >= top) continue;
        if (lake && sy >= top) continue;

        let size = 0;
        let u = 0;
        let hue = 0;
        for (let k = 0; k < CURTAINS.length; k++) {
          const i = k * columns + x;
          const e = env[i];
          if (e <= 0.01) continue;
          const v = (hem[i] - sy) / tall[i];
          if (v < -FRINGE || v >= 1) continue;
          // Bright at the hem, thinning upwards, and the rays take over higher up.
          const shape = v < 0 ? 0.85 * (1 + v / FRINGE) : (1 - v) ** 0.9;
          const rays = 1 - (1 - ray[i]) * (0.15 + 0.85 * clamp(v * 1.2));
          const s = 0.95 * shape * e * rays;
          if (s > size) {
            size = s;
            u = v;
            hue = pink[i];
          }
        }

        if (lake) {
          // Still water: a quiet layer of small dots, with the curtains' faint copy on top.
          const d = (y - horizon) / lakeDeep;
          const ripple = 0.8 + 0.2 * Math.sin(y * 1.7 + x * 0.12 - time * 0.4);
          const copy = size * 0.45 * (1 - 0.6 * d) * ripple;
          if (copy > 0.2) dot(x, y, copy * dim, shade(u, hue));
          else dot(x, y, 0.2 * dim, WATER);
          continue;
        }
        // A low glow behind the hills, so they read as a dark line against it.
        const haze = y > horizon - rows * 0.26 ? 0.62 * (1 - (horizon - y) / (rows * 0.26)) : 0;
        // Stars are steady, and only give way as light drifts over them.
        const star = hash(x, y + 0.5);
        const glint = star > 0.988 && y < top - 2 ? (0.16 + 0.2 * ((star - 0.988) / 0.012)) * (1 - clamp(Math.max(size, haze) * 5)) : 0;
        if (glint > size && glint > haze) dot(x, y, glint * dim, STAR);
        else if (size > haze && size > 0.03) dot(x, y, size * clamp(top - y) * dim, shade(u, hue));
        else if (haze > 0.03) dot(x, y, haze * clamp(top - y) * dim, WATER);
      }
    }
  },
};
