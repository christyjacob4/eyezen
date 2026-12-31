import { clamp, ease, type Field, hash, INK, noise, ridge } from "./field";
import { FLICK, screenAt, scrolled } from "./screens";

/** Seconds: five flicks down the screen, the change, a good long look at the view, and back again. */
const SCREEN = FLICK * 5;
const TURN = 1.5;
const VIEW = 12;
const BACK = 1;
const LOOP = SCREEN + TURN + VIEW + BACK;
/** How long the page sits still after it loads, before the first flick. */
const PAUSE = 1.6;

/** The share of the height left empty at the top on a wide page, for the nav. */
const CLEAR = 0.105;

type Lit = { x: number; y: number; color: string; size: number; row: number; order: number; of: number };
type Moment = {
  /** 0 is the screen, 1 is the view, and in between it's changing. */
  p: number;
  /** Seconds since the change began. */
  since: number;
  /** Rows the screen has scrolled. It holds still while it changes. */
  scroll: number;
  wide: boolean;
  start: number;
  width: number;
  top: number;
};

function moment({ columns, rows, time }: Field): Moment {
  const t = time % LOOP;
  const wide = columns > 90;
  const start = Math.floor(columns * (wide ? 0.5 : 0.06));
  const p = t < SCREEN ? 0 : t < SCREEN + TURN ? (t - SCREEN) / TURN : t < SCREEN + TURN + VIEW ? 1 : 1 - (t - SCREEN - TURN - VIEW) / BACK;
  const read = Math.floor(time / LOOP) * SCREEN + Math.min(t, SCREEN);
  return { p, since: t - SCREEN, scroll: Math.round(scrolled(read)), wide, start, width: columns - start - (wide ? 7 : 3), top: Math.floor(rows * (wide ? CLEAR : 0.6)) };
}

let kept: { key: string; lit: Lit[] } = { key: "", lit: [] };
/** Every dot on the screen as it is now, a row at a time. */
function litDots({ columns, rows }: Field, m: Moment): Lit[] {
  const key = `${columns} ${rows} ${m.scroll}`;
  if (kept.key === key) return kept.lit;
  const lit: Lit[] = [];
  for (let y = m.top; y < rows; y++) {
    const row: Lit[] = [];
    for (let u = 0; u < m.width; u++) {
      const dot = screenAt(u, y + m.scroll, m.width);
      if (dot) row.push({ x: m.start + u, y, color: dot[0], size: dot[1], row: y, order: row.length, of: 0 });
    }
    for (const dot of row) dot.of = row.length;
    lit.push(...row);
  }
  kept = { key, lit };
  return lit;
}

/** The faint grid behind the screen. */
function grid(f: Field, strength: number) {
  if (strength < 0.4) return;
  for (let y = 0; y < f.rows; y++) for (let x = 0; x < f.columns; x++) f.dot(x, y, 0.14 * strength, "#3a4a42");
}

const mixHex = (a: string, b: string, t: number) => {
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  // Eight steps is plenty, and keeps the number of colours to fill down.
  const k = Math.round(clamp(t) * 8) / 8;
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

/** Quieter dots behind the words, from 0.3 to 1. */
function hush(x: number, y: number, columns: number, rows: number, wide: boolean) {
  if (!wide) return 1;
  const across = clamp((x / columns - 0.36) / 0.14);
  const down = clamp((y / rows - 0.78) / 0.1);
  return 0.3 + 0.7 * Math.max(across, down);
}

function stars(f: Field, strength: number, floor: number, wide: boolean) {
  if (strength < 0.05) return;
  for (let y = 0; y < floor; y++)
    for (let x = 0; x < f.columns; x++)
      if (hash(x * 1.7, y * 3.1) > 0.9935 && (wide ? y > f.rows * 0.1 && (x > f.columns * 0.5 || y < f.rows * 0.2) : y > f.rows * 0.56)) f.dot(x, y, strength * (0.32 + 0.15 * Math.sin(f.time * 1.5 + x)), INK.cream);
}

// ---------------------------------------------------------------------------
// 1. Sea: every line on the screen lets go, spreads out and becomes a wave.
// ---------------------------------------------------------------------------

const wave = (x: number, y: number, depth: number, t: number) =>
  0.5 * Math.sin((x * 0.1) / (0.35 + depth) + t * 0.9 + y * 0.9) + 0.35 * Math.sin((x * 0.037) / (0.35 + depth) - t * 0.55 + y * 1.7) + 0.15 * Math.sin(x * 0.31 + t * 1.3 + y * 0.4);

function sea(f: Field) {
  const { columns, rows, time, dot } = f;
  const m = moment(f);
  const horizon = Math.floor(rows * (m.wide ? 0.63 : 0.79));
  const deep = rows - horizon;
  const sunX = columns * (m.wide ? 0.745 : 0.62);
  const sunR = Math.min(rows * 0.15, columns * 0.17);
  const risen = ease((m.p - 0.35) / 0.65);
  const sunY = horizon + sunR * 1.05 - risen * sunR * 1.5;

  grid(f, 1 - m.p * 1.6);
  if (m.p > 0) {
    stars(f, ease((m.p - 0.5) * 2), horizon - 4, m.wide);
    // The sun, and its glow in the sky.
    for (let y = Math.floor(sunY - sunR * 2.6); y < horizon; y++)
      for (let x = Math.floor(sunX - sunR * 3); x < sunX + sunR * 3; x++) {
        const away = Math.hypot(x - sunX, y - sunY) / sunR;
        if (away < 1) dot(x, y, 0.94, INK.sun);
        else if (away < 2.7) dot(x, y, risen * 0.34 * (1 - (away - 1) / 1.7) ** 1.6, INK.sun);
      }
  }

  // The water fills in between the lines as they arrive.
  const filled = ease((m.p - 0.3) / 0.6);
  if (filled > 0)
    for (let j = 0; j < deep; j++) {
      const depth = j / deep;
      for (let x = 0; x < columns; x++) {
        const w = wave(x, j, depth, time);
        const size = filled * (0.2 + 0.56 * depth) * (0.66 + 0.42 * w);
        const path = Math.abs(x - sunX - Math.sin(j * 1.3 + time * 0.8) * (1 + depth * 3)) / (sunR * (0.5 + depth * 0.75));
        const lit = path < 1 && w > -0.25 + path * 0.7;
        const y = horizon + j + w * (0.1 + 0.4 * depth);
        dot(x, y, lit ? Math.min(0.94, size * 1.3 + 0.12) : size * hush(x, horizon + j, columns, rows, m.wide), lit ? INK.sun : w > 0.62 ? "#9fc0fb" : depth < 0.3 ? "#41639c" : "#5480c8");
      }
    }

  // The lines themselves. Low ones go first, and each spreads until it's as wide as the page.
  for (const d of litDots(f, m)) {
    if (m.p >= 1) break;
    const down = (d.row - m.top) / Math.max(1, rows - m.top);
    const go = ease((m.p - (1 - down) * 0.28 - hash(d.row, 3) * 0.06) / 0.62);
    if (go <= 0) {
      dot(d.x, d.y, d.size, d.color);
      continue;
    }
    const toX = ((d.order + 0.5) / d.of) * columns;
    const j = Math.floor(down * (deep - 1));
    const toY = horizon + j + wave(toX, j, j / deep, time) * (0.1 + (0.4 * j) / deep);
    const x = d.x + (toX - d.x) * go;
    // Settling, not dropping: it dips a little below its place and comes up.
    const y = d.y + (toY - d.y) * go + Math.sin(go * Math.PI) * 1.4;
    const gone = clamp((m.p - 0.8) / 0.2);
    const quiet = 1 - clamp(go * 3) * (1 - hush(x, y, columns, rows, m.wide)) * 1.2;
    dot(x, y, d.size * (1 - 0.55 * go) * (1 - gone) * quiet, mixHex(d.color, "#9fc0fb", go * 1.1));
  }
}

// ---------------------------------------------------------------------------
// 2. Fireflies: the words fall into tall grass, and the bright ones drift off.
// ---------------------------------------------------------------------------

const FLIES = 30;

function fireflies(f: Field) {
  const { columns, rows, time, dot } = f;
  const m = moment(f);
  const grown = ease((m.p - 0.12) / 0.75);
  const floor = m.wide ? 0.72 : 0.82;

  const wind = (x: number) => Math.sin(x * 0.045 - time * 1.1) * 0.6 + Math.sin(x * 0.019 - time * 0.6) * 0.4;
  const layers = [
    { base: floor + 0.05, tall: 0.27, gap: 1.9, color: "#1b5636", tip: "#2a7049", size: 0.46 },
    { base: floor + 0.14, tall: 0.27, gap: 2.1, color: "#17693c", tip: "#1f8a4f", size: 0.64 },
    { base: floor + 0.24, tall: 0.26, gap: 2.4, color: INK.deep, tip: INK.leaf, size: 0.82 },
  ];

  grid(f, 1 - m.p * 1.6);
  if (m.p > 0) {
    stars(f, ease((m.p - 0.4) * 2), rows * (floor - 0.12), m.wide);
    for (const [i, l] of layers.entries()) {
      const groundAt = (x: number) => rows * (l.base + (1 - grown) * 0.12) - (ridge(x * 0.014 + i * 9, i * 13) - 0.4) * rows * 0.1;
      for (let x = 0; x < columns; x++)
        for (let y = Math.floor(groundAt(x)); y < rows; y++) dot(x, y, l.size * grown * hush(x, y, columns, rows, m.wide), l.color);
      for (let k = -4; k * l.gap < columns + 4; k++) {
        const root = (k + hash(k, i * 7) * 0.9) * l.gap;
        const tall = rows * l.tall * grown * (0.25 + 0.75 * hash(k, i * 7 + 1) ** 1.6) * (0.55 + 0.7 * noise(root * 0.05, i * 3 + 2));
        const lean = (hash(k, i * 7 + 2) - 0.5) * 0.7 + wind(root + i * 25) * 0.3;
        const ground = groundAt(root);
        for (let up = 0; up < tall; up += 0.95) {
          const u = up / tall;
          const x = root + lean * tall * u ** 1.9 * 0.75;
          const y = ground - up * (1 - 0.18 * Math.abs(lean) * u);
          dot(x, y, l.size * (1 - 0.62 * u) * hush(x, y, columns, rows, m.wide), u > 0.72 ? l.tip : l.color);
        }
      }
    }
  }

  const lit = litDots(f, m);
  if (m.p < 1)
    for (const d of lit) {
      // Let go at different moments, then fall faster and faster.
      const wait = hash(d.x, d.y) * 0.34 + ((rows - d.y) / rows) * 0.16;
      const fall = clamp((m.p - wait) / 0.42);
      const land = rows * (floor + 0.06 + 0.1 * hash(d.y, d.x));
      const y = d.y + Math.max(0, land - d.y) * fall * fall;
      dot(d.x + Math.sin(fall * 5 + d.x) * fall * 1.2, y, d.size * (1 - 0.8 * clamp((fall - 0.75) / 0.25)), mixHex(d.color, INK.deep, fall));
    }

  // The brightest dots don't fall. They wander.
  const bright = lit.filter((d) => d.color === INK.sun || d.color === INK.cream || d.color === INK.sky);
  if (m.p > 0 && bright.length)
    for (let i = 0; i < FLIES; i++) {
      const from = bright[Math.floor(hash(i, 1) * bright.length)];
      const [hx, hy] = [columns * ((m.wide ? 0.52 : 0.06) + (m.wide ? 0.45 : 0.88) * hash(i, 2)), rows * (floor - (m.wide ? 0.42 : 0.1) + (m.wide ? 0.44 : 0.2) * hash(i, 3))];
      const [a, b] = [0.22 + 0.3 * hash(i, 4), 0.17 + 0.28 * hash(i, 5)];
      const toX = hx + Math.sin(time * a + i) * columns * 0.035 + Math.sin(time * a * 2.3 + i * 2) * 2;
      const toY = hy + Math.cos(time * b + i * 3) * rows * 0.05;
      const go = ease((m.p - 0.08 * hash(i, 6)) / 0.9);
      const [x, y] = [from.x + (toX - from.x) * go, from.y + (toY - from.y) * go - Math.sin(go * Math.PI) * rows * 0.05];
      // They glow and fade, each in its own time, but never all go dark.
      const glow = 0.35 + 0.65 * ease(0.5 + 0.75 * Math.sin(time * (0.8 + hash(i, 7)) + i * 1.7));
      const lamp = m.p < 1 ? 1 - go + go * glow : glow;
      const [cx, cy] = [Math.round(x), Math.round(y)];
      dot(x, y, 0.5 + 0.55 * lamp, INK.sun);
      for (let v = -3; v <= 3; v++)
        for (let u = -3; u <= 3; u++) {
          const away = Math.hypot(cx + u - x, cy + v - y);
          if (away > 0.8 && away < 3.4) dot(cx + u, cy + v, go * lamp * 0.42 * (1 - away / 3.4), INK.sun);
        }
    }
}

// ---------------------------------------------------------------------------
// 3. Refocus: the screen blurs past you and the mountains behind it sharpen.
// ---------------------------------------------------------------------------

const alpha = (hex: string, a: number) => `${hex}${Math.round(clamp(Math.round(a * 12) / 12) * 255).toString(16).padStart(2, "0")}`;

function refocus(f: Field) {
  const { columns, rows, time, dot } = f;
  const m = moment(f);
  const [vx, vy] = [columns * (m.wide ? 0.74 : 0.6), rows * (m.wide ? 0.5 : 0.78)];
  const near = ease(m.p / 0.72);
  const sharp = ease((m.p - 0.3) / 0.7);
  const floor = m.wide ? 0.5 : 0.76;
  const layers = [
    { base: floor + 0.02, reach: 0.34, scale: 0.021, color: "#34507f" },
    { base: floor + 0.16, reach: 0.26, scale: 0.017, color: "#476ba8" },
    { base: floor + 0.3, reach: 0.18, scale: 0.013, color: "#5f8ad2" },
    { base: floor + 0.44, reach: 0.17, scale: 0.02, color: "#86aef2" },
  ];
  const sunR = Math.min(rows * 0.085, columns * 0.09);
  const [sunX, sunY] = [columns * (m.wide ? 0.8 : 0.72), rows * (floor - 0.17)];

  grid(f, 1 - m.p * 2.4);
  if (m.p > 0.25) {
    const soft = 1 - sharp;
    const see = clamp((m.p - 0.25) / 0.35) * (1 - soft * 0.55);
    stars(f, sharp * 0.8, rows * (floor - 0.24), m.wide);
    for (let x = 0; x < columns; x++) {
      const tops = layers.map((l, i) => rows * l.base - (ridge(x * l.scale + 20 + i * 11, 31 + i * 5) - 0.4) * rows * l.reach);
      for (let y = Math.floor(rows * 0.08); y < rows; y++) {
        // Out of focus, one dot in nine is enough: they're big, and the rest arrive as it sharpens.
        const keep = x % 3 === 0 && y % 3 === 0;
        const spread = keep ? 1 + soft * 3.4 : clamp((0.62 - soft) / 0.5);
        if (spread < 0.05) continue;
        let layer = -1;
        for (let i = layers.length - 1; i >= 0 && layer < 0; i--) if (y >= tops[i]) layer = i;
        if (layer < 0) {
          const away = Math.hypot(x - sunX, y - sunY) / sunR;
          if (away < 1) dot(x, y, 0.94 * spread, alpha(INK.sun, see));
          else if (away < 4.2) dot(x, y, 0.3 * (1 - (away - 1) / 3.2) ** 1.7 * spread, alpha(INK.sun, see));
          continue;
        }
        // Mist lies in the valleys and drifts.
        const down = (y - tops[layer]) / (rows * 0.15);
        const mist = 0.5 + 0.5 * noise(x * 0.045 - time * 0.16 * (layer + 1), layer * 3);
        const size = (0.36 + layer * 0.14) * (1 - 0.72 * clamp(down) * mist);
        dot(x, y, size * spread * hush(x, y, columns, rows, m.wide), alpha(layers[layer].color, see));
      }
    }
    // A few birds, a long way off.
    if (sharp > 0.6 && m.wide)
      for (let i = 0; i < 5; i++) {
        const x = columns * 0.52 + m.since * 2.2 + [0, -4, -5, -9, -11][i];
        const y = rows * (floor - 0.32) + [0, -2, 2, -3, 3][i] + Math.sin(time * 0.6) * 1.5;
        const flap = Math.sin(time * 7 + i) > 0 ? -0.7 : 0.35;
        dot(x, y, 0.5, INK.cream);
        dot(x - 1, y + flap, 0.42, INK.cream);
        dot(x + 1, y + flap, 0.42, INK.cream);
      }
  }

  if (near >= 1) return;
  const zoom = 1 + near * near * 1.5;
  for (const d of litDots(f, m)) {
    const [x, y] = [vx + (d.x - vx) * zoom, vy + (d.y - vy) * zoom];
    const pick = hash(d.x, d.y);
    // One in eight swells into a soft disc, the way lights do out of focus. The rest shrink away.
    if (near < 0.02 || pick > 0.125) dot(x, y, d.size * (1 - clamp(near / 0.34)), d.color);
    else dot(x, y, d.size * (1 + near * 9), alpha(d.color, (1 - near) ** 0.9 * (0.4 + pick * 3.2) * (near < 0.1 ? 1 : 0.25 + 0.75 * hush(x, y, columns, rows, m.wide))));
  }
}

const views = [sea, fireflies, refocus];

/** The hero's picture: the screen, then the sea, the screen again, then fireflies, and so on round. */
export function screenToView(field: Field) {
  const f = { ...field, time: Math.max(0, field.time - PAUSE) };
  views[Math.floor(f.time / LOOP) % views.length](f);
}
/** A moment to hold when nothing should move: the sea, with the sun up. */
export const STILL = PAUSE + SCREEN + TURN + 2;
