import { clamp, hash, INK } from "./field";

/**
 * A day of screens as one long strip of dots: an inbox, a document, a chat, a
 * spreadsheet, a video call, a calendar, a photo, a chart and a little code.
 * `at(u, v)` is the dot at a column and row of a block, or null for none.
 */
export type Dot = [color: string, size: number] | null;
type Block = { rows: number; at: (u: number, v: number, width: number) => Dot };

const GREY = "#6b7b72";
const DIM = "#44554c";
const PANEL = "#2b3a33";
const paints = [INK.sky, INK.sun, INK.leaf, INK.cream];

/** Is column `u` part of a word? Words are a few dots long with a dot between them. */
function word(u: number, line: number) {
  let x = 0;
  for (let i = 0; x <= u; i++) {
    const length = 2 + Math.floor(hash(line, i) * 6);
    if (u < x + length) return true;
    x += length + 1;
  }
  return false;
}
const text = (u: number, line: number, length: number, color: string, size = 0.72): Dot => (u >= 0 && u < length && word(u, line) ? [color, size] : null);
/** Inside a box with its corners taken off. */
const box = (u: number, v: number, x: number, y: number, w: number, h: number) =>
  u >= x && u < x + w && v >= y && v < y + h && !((u === x || u === x + w - 1) && (v === y || v === y + h - 1));

const inbox: Block = {
  rows: 36,
  at(u, v, width) {
    const [i, y] = [Math.floor(v / 6), v % 6];
    if (Math.hypot(u - 2, y - 2) < 2.4) return [paints[i % 4], 0.84];
    if (y === 1) return u > width - 7 ? text(u - width + 6, 90 + i, 5, GREY) : text(u - 8, 10 + i, 9 + Math.floor(hash(i, 1) * 9), INK.cream, 0.86);
    if (y === 3) return text(u - 8, 30 + i, Math.floor(width * (0.45 + hash(i, 2) * 0.35)), GREY);
    return null;
  },
};

const letter: Block = {
  rows: 30,
  at(u, v, width) {
    if (v < 2) return u < 30 && word(u, 3) ? [INK.cream, 0.92] : null;
    const line = Math.floor((v - 5) / 2);
    if (v < 5 || (v - 5) % 2 || line === 5 || line === 11) return null;
    return text(u, 200 + line, Math.floor(width * (line === 4 || line === 10 ? 0.38 : 0.74 + hash(line, 4) * 0.1)), GREY, 0.7);
  },
};

const bubbles = [
  { y: 0, h: 5, w: 34, mine: false },
  { y: 7, h: 5, w: 26, mine: true },
  { y: 14, h: 7, w: 42, mine: false },
  { y: 23, h: 5, w: 18, mine: true },
];
const chat: Block = {
  rows: 28,
  at(u, v, width) {
    const wide = Math.min(width, 72);
    for (const [i, b] of bubbles.entries()) {
      const w = Math.min(b.w, wide - 8);
      const x = b.mine ? wide - w : 0;
      if (!box(u, v, x, b.y, w, b.h)) continue;
      const line = v - b.y;
      if (line % 2 === 0 && line > 0 && line < b.h - 1 && u > x + 2 && u < x + w - (line === b.h - 3 ? 9 : 3) && word(u - x - 3, 300 + i * 9 + line)) return [INK.cream, 0.74];
      return [b.mine ? INK.deep : PANEL, 0.9];
    }
    return null;
  },
};

const sheet: Block = {
  rows: 25,
  at(u, v, width) {
    const columns = width > 70 ? 6 : 5;
    const cell = Math.floor(width / columns);
    const [c, x] = [Math.floor(u / cell), u % cell];
    if (c >= columns || u >= columns * cell - 1) return null;
    const [r, y] = [Math.floor(v / 3), v % 3];
    if (v >= 24) return null;
    if (r === 0) return y < 2 && x < cell - 1 ? [INK.leaf, 0.86] : null;
    if (y !== 1) return y === 2 && x < cell - 1 ? [DIM, 0.3] : null;
    const length = c === 0 ? cell - 4 : 3 + Math.floor(hash(r, c) * 4);
    const from = c === 0 ? 0 : cell - 3 - length;
    return x >= from && x < from + length ? [c === columns - 1 && r % 3 === 0 ? INK.sun : c === 0 ? INK.cream : GREY, 0.74] : null;
  },
};

const call: Block = {
  rows: 31,
  at(u, v, width) {
    const w = Math.floor((Math.min(width, 84) - 4) / 3);
    const [c, x] = [Math.floor(u / (w + 2)), u % (w + 2)];
    const [r, y] = [Math.floor(v / 16), v % 16];
    if (c > 2 || r > 1 || !box(x, y, 0, 0, w, 14)) return null;
    const [mx, my] = [x - (w - 1) / 2, y - 6];
    const person = paints[(c + r * 2) % 4];
    if (Math.hypot(mx, my) < 2.9) return [person, 0.88];
    if (y > 9 && Math.hypot(mx / 1.45, y - 14.5) < 4.6) return [person, 0.7];
    return [PANEL, 0.86];
  },
};

const events = [
  [0, 3, 7, 0], [0, 13, 5, 2], [1, 6, 9, 1], [2, 2, 5, 3], [2, 10, 8, 0], [3, 5, 6, 2], [3, 14, 5, 1], [4, 3, 11, 0],
] as const;
const calendar: Block = {
  rows: 23,
  at(u, v, width) {
    const w = Math.floor(Math.min(width, 85) / 5);
    const [day, x] = [Math.floor(u / w), u % w];
    if (day > 4) return null;
    if (v === 0) return x < 3 ? [GREY, 0.7] : null;
    for (const [d, y, h, paint] of events) if (d === day && box(x, v, 0, y, w - 2, h)) return [v === y + 1 && x > 1 && x < w - 6 && word(x, d + y) ? INK.ink : paints[paint], 0.86];
    return v % 5 === 2 ? [DIM, 0.3] : null;
  },
};

const photo: Block = {
  rows: 24,
  at(u, v, width) {
    const w = Math.min(width, 66);
    if (!box(u, v, 0, 0, w, 22)) return null;
    const hill = 14 - Math.sin(u * 0.11 + 0.8) * 3.4 - Math.sin(u * 0.05) * 2;
    if (v > hill + 4) return [INK.leaf, 0.88];
    if (v > hill) return [INK.leaf, 0.6];
    if (Math.hypot(u - w * 0.7, v - 6) < 3.6) return [INK.sun, 0.92];
    return [INK.sky, 0.5 + 0.34 * clamp(1 - v / 16)];
  },
};

const chart: Block = {
  rows: 21,
  at(u, v, width) {
    const bars = Math.floor(Math.min(width, 80) / 6);
    const [b, x] = [Math.floor(u / 6), u % 6];
    if (b >= bars) return null;
    if (v === 20) return [GREY, 0.4];
    const tall = 4 + Math.floor((0.35 + 0.65 * hash(b, 8)) * (6 + b * 0.8));
    return x < 4 && v < 19 && v >= 19 - tall ? [b === bars - 2 ? INK.sun : INK.sky, 0.86] : null;
  },
};

const code: Block = {
  rows: 23,
  at(u, v) {
    if (v % 3) return null;
    const line = v / 3;
    const indent = [0, 2, 4, 4, 2, 2, 0, 0][line] ?? 0;
    let x = indent;
    for (let i = 0; i < 6; i++) {
      const length = 3 + Math.floor(hash(line, i + 40) * 7);
      if (u >= x && u < x + length) return x - indent < 26 + hash(line, 5) * 22 ? [[INK.sky, INK.cream, INK.sun, INK.leaf][Math.floor(hash(line, i + 70) * 4)], 0.78] : null;
      x += length + 1;
    }
    return null;
  },
};

const GAP = 7;
const strip = [inbox, chat, letter, photo, sheet, call, code, calendar, chart];
const tall = strip.reduce((sum, b) => sum + b.rows + GAP, 0);

/** The dot at a column, `row` rows down the strip, which goes round and round. */
export function screenAt(u: number, row: number, width: number): Dot {
  let v = ((row % tall) + tall) % tall;
  for (const block of strip) {
    if (v < block.rows) return block.at(u, v, width);
    v -= block.rows + GAP;
    if (v < 0) return null;
  }
  return null;
}

/** Seconds from one flick of the wheel to the next, with a short look in between. */
export const FLICK = 0.67;

/** Rows scrolled after `time` seconds. */
export function scrolled(time: number) {
  const flick = Math.floor(time / FLICK);
  const t = clamp((time / FLICK - flick) / 0.82);
  return 17 * (flick + 1 - (1 - t) ** 3);
}
