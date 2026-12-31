import { clamp, hash, INK } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

/** Brightest to dimmest for the near jellyfish, then the same for the two far ones, then the rays. */
const PALETTE = [INK.cream, INK.pale, INK.sky, INK.blue, "#5a86c8", "#456fb0", "#34568f", "#2a4a80", "#24508f"];
const FAR = 4;
const RAY = 8;

// What each cell of the frame will show: one dot, the biggest of whatever lands there.
let cells = 0;
let size = new Float32Array(0);
let tone = new Uint8Array(0);
let wide = 0;
let high = 0;

function put(x: number, y: number, s: number, shade: number) {
  if (x < 0 || y < 0 || x >= wide || y >= high || s <= 0.02) return;
  const i = y * wide + x;
  if (s > size[i]) {
    size[i] = s;
    tone[i] = shade;
  }
}

/** A soft round mark at a fractional place, so a thing that moves slowly never jumps from cell to cell. */
function blob(x: number, y: number, reach: number, s: number, shade: number) {
  const fx = Math.floor(x);
  const fy = Math.floor(y);
  const r = Math.ceil(reach);
  for (let j = fy - r; j <= fy + r + 1; j++)
    for (let i = fx - r; i <= fx + r + 1; i++) put(i, j, s * clamp(reach - Math.hypot(i - x, j - y) + 0.5), shade);
}

/** 0 at rest, 1 when the bell is squeezed shut: a quicker squeeze, then a long, easy opening. */
function squeeze(p: number) {
  const q = p - Math.floor(p);
  return q < 0.4 ? 0.5 - 0.5 * Math.cos((Math.PI * q) / 0.4) : 0.5 + 0.5 * Math.cos((Math.PI * (q - 0.4)) / 0.6);
}

type Jelly = {
  /** Where the middle of the rim sits, as shares of the screen, and how big the bell is next to the big one. */
  x: number;
  y: number;
  scale: number;
  /** Seconds a pulse takes, and where in it the jellyfish starts. */
  period: number;
  phase: number;
  tentacles: number;
  /** The first colour in the palette for this one, and how bright its dots are. */
  base: number;
  bright: number;
  seed: number;
};

const JELLIES: Jelly[] = [
  { x: 0.84, y: 0.44, scale: 0.26, period: 7.3, phase: 0.6, tentacles: 6, base: FAR, bright: 0.8, seed: 5 },
  { x: 0.17, y: 0.52, scale: 0.34, period: 6.4, phase: 0.3, tentacles: 7, base: FAR, bright: 0.85, seed: 9 },
  { x: 0.5, y: 0.65, scale: 1, period: 5, phase: 0, tentacles: 11, base: 0, bright: 1, seed: 2 },
];

function jelly(columns: number, rows: number, t: number, j: Jelly) {
  const R0 = Math.min(columns * 0.17, rows * 0.26) * j.scale;
  const H0 = R0 * 0.78;
  const p = t / j.period + j.phase;
  const c = squeeze(p);
  const lift = (lag: number) => R0 * 0.2 * squeeze(p - 0.08 - lag);
  const R = R0 * (1 - 0.18 * c);
  const Hb = H0 * (1 + 0.15 * c);
  const concave = 0.32 + 0.14 * c;
  const cx = columns * j.x + R0 * 0.06 * Math.sin(t * 0.06 + j.seed);
  const home = rows * j.y;
  const rim = home - lift(0);
  const tint = (n: number) => j.base + n;
  const dim = j.bright;

  // Where the bell's top and underside lie above a given column.
  const q = (dx: number) => Math.sqrt(Math.max(0, 1 - dx * dx));
  const top = (dx: number, rimY: number) => rimY - Hb * q(dx);
  // The lip scallops a little, and the underside arches up into the bell.
  const under = (dx: number, rimY: number) => Math.max(rimY - concave * Hb * q(dx) + 0.6 * Math.cos(dx * Math.PI * 9), top(dx, rimY) + 1.1);

  // The tentacles, behind the bell: thin, pale near the top and fading to blue, trailing the pulse in slow waves.
  const length = rows * 0.36 * Math.sqrt(j.scale) * (j.scale < 1 ? 0.9 : 1);
  for (let i = 0; i < j.tentacles; i++) {
    const u = -0.9 + (1.8 * i) / (j.tentacles - 1) + (hash(i, j.seed) - 0.5) * 0.12;
    const x0 = cx + u * R;
    const y0 = under(u, home) + 0.3;
    const long = length * (0.7 + 0.5 * hash(i, j.seed + 1));
    const ph = hash(i, j.seed + 2) * 6.28;
    const steps = Math.ceil(long * 1.6);
    for (let k = 0; k <= steps; k++) {
      const s = k / steps;
      const sway = R * 0.38 * s ** 1.1 * Math.sin(s * 5.5 - t * 0.7 + ph) + R * 0.1 * s * Math.sin(s * 11 - t * 1.1 + ph * 1.7);
      const x = x0 + u * R * 0.12 * s + sway;
      const y = y0 + s * long - lift(0.3 * s);
      const fade = 1 - 0.55 * s ** 1.3;
      blob(x, y, 0.5, 0.62 * fade * dim, tint(s < 0.22 ? 1 : s < 0.6 ? 2 : 3));
    }
  }

  // Four frilled arms hanging from the middle of the underside.
  for (let i = 0; i < 4; i++) {
    const u = -0.2 + i * 0.133;
    const x0 = cx + u * R;
    const y0 = under(u, home) - Hb * 0.04;
    const long = length * (0.52 + 0.14 * hash(i, j.seed + 3));
    const ph = hash(i, j.seed + 4) * 6.28;
    const steps = Math.ceil(long * 1.6);
    for (let k = 0; k <= steps; k++) {
      const s = k / steps;
      const x = x0 + R * 0.22 * s * Math.sin(s * 6 - t * 0.6 + ph);
      const y = y0 + s * long - lift(0.25 * s);
      const frill = 1.1 + 0.35 * Math.sin(s * 13 - t * 0.5 + ph);
      blob(x, y, frill * (1 - 0.5 * s) * Math.max(0.7, Math.sqrt(j.scale)), 0.8 * (1 - 0.4 * s) * dim, tint(s < 0.5 ? 0 : 1));
    }
  }

  // The bell: a dome with a thin lip, a bright upper edge, soft ribs and a pale highlight.
  // Distances to its two surfaces are measured across the ellipse, so a cell near the steep side changes slowly as the bell moves.
  const Ri = R * 0.93;
  const Hi = Hb * concave;
  for (let y = Math.floor(rim - Hb - 2); y <= Math.ceil(rim + 3); y++)
    for (let x = Math.floor(cx - R - 2); x <= Math.ceil(cx + R + 2); x++) {
      const px = x - cx;
      const py = y - rim;
      let outer = R - Math.abs(px);
      let inner = Ri - Math.abs(px);
      if (py <= 0) {
        const e = Math.hypot(px / R, py / Hb);
        outer = ((1 - e) * e) / Math.max(1e-6, Math.hypot(px / (R * R), py / (Hb * Hb)));
        const ei = Math.hypot(px / Ri, py / Hi);
        inner = ei < 1e-6 ? Hi : ((1 - ei) * ei) / Math.max(1e-6, Math.hypot(px / (Ri * Ri), py / (Hi * Hi)));
      }
      const cover = clamp(outer + 0.5) * clamp(0.5 - inner) * (py > 0 ? clamp(1.8 - py) : 1);
      if (cover <= 0.02) continue;
      const dx = clamp(px / R, -1, 1);
      // How bright this part of the bell is, 0 to 1: size and colour both follow it, so nothing jumps.
      const w = outer / Math.max(0.5, outer - inner);
      const glow = Math.hypot((px + 0.38 * R) / (0.3 * R), (py + Hb * 0.7) / (0.2 * Hb));
      const edge = clamp((1.8 - outer) / 0.6);
      const lip = 0.7 * clamp((1.6 + inner) / 0.6);
      const body = 0.62 - 0.3 * clamp((w - 0.35) / 0.4) + 0.06 * Math.cos(dx * Math.PI * 8);
      const lum = Math.max(edge, lip, 0.8 * clamp(1.4 - glow), body);
      const shade = lum > 0.85 ? 0 : lum > 0.68 ? 1 : lum > 0.45 ? 2 : 3;
      put(x, y, (0.4 + 0.55 * lum) * cover * dim, tint(shade));
    }

  // A horseshoe inside the bell, the part that gives a jellyfish its look.
  const gy = rim - Hb * 0.58;
  for (let a = 0.3; a < 6.0; a += 0.2) {
    if (Math.abs(a - Math.PI / 2) < 0.7) continue;
    blob(cx + 0.26 * R * Math.cos(a), gy + 0.13 * Hb * Math.sin(a), 0.6, 0.8 * dim, tint(1));
  }
}

export const deep: BreakIdea = {
  id: "deep",
  name: "Deep water",
  idea: "One large jellyfish, softly lit, opening and closing as it rises.",
  ground: "#12294f",
  text: "#fff9ec",
  words: "upper",
  loop: "deep",
  tone: "tone-night",
  draw(f, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;
    const t = m.t;

    if (cells !== columns * rows) {
      cells = columns * rows;
      wide = columns;
      high = rows;
      size = new Float32Array(cells);
      tone = new Uint8Array(cells);
    }
    size.fill(0);

    // Broad, faint rays leaning down from the top left.
    for (let k = 0; k < 4; k++) {
      const half = columns * (0.05 + 0.012 * k);
      const sway = columns * 0.02 * Math.sin(t * 0.03 + k * 2);
      for (let y = 0; y < rows * 0.85; y++) {
        const fade = (1 - y / (rows * 0.85)) ** 1.5;
        const centre = columns * (0.2 + 0.19 * k) + y * 0.28 + sway;
        for (let x = Math.max(0, Math.floor(centre - half)); x <= Math.min(columns - 1, Math.ceil(centre + half)); x++) {
          const near = 1 - Math.abs(x - centre) / half;
          if (near > 0) put(x, y, 0.2 * near * near * fade, RAY);
        }
      }
    }

    // A few specks of drifting dust.
    for (let i = 0; i < 24; i++) {
      const y = (hash(i, 2) * rows + t * (0.5 + 0.5 * hash(i, 3))) % rows;
      const x = hash(i, 1) * columns + 3 * Math.sin(t * 0.1 + i);
      blob(x, y, 0.45, 0.45 * Math.sqrt(Math.sin((Math.PI * y) / rows)), 2);
    }

    for (const j of JELLIES) jelly(columns, rows, t, j);

    for (let y = 0; y < rows; y++)
      for (let x = 0; x < columns; x++) {
        const i = y * columns + x;
        if (size[i] > 0.03) dot(x, y, Math.min(1, size[i]) * dim, PALETTE[tone[i]]);
      }
  },
};
