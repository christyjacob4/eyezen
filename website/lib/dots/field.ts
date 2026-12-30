/** What a moving picture made of dots is drawn with. `DotCanvas` puts it on the page. */
export const INK = { ink: "#17211c", cream: "#fff9ec", sky: "#bbd4ff", pale: "#dfe9ff", leaf: "#25b35f", deep: "#119149", sun: "#ffdc3d", blue: "#8fb5fb" };

export type Field = {
  /** Columns and rows on show. Row 0 is the top. */
  columns: number;
  rows: number;
  time: number;
  /** Draws a dot in a cell, `size` a share of the cell. */
  dot: (x: number, y: number, size: number, color: string) => void;
};

export const clamp = (x: number, low = 0, high = 1) => Math.min(high, Math.max(low, x));
export const ease = (x: number) => {
  const t = clamp(x);
  return t * t * (3 - 2 * t);
};
/** The same "random" number from 0 to 1 every time for a pair of numbers. */
export const hash = (a: number, b = 0) => {
  const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453;
  return s - Math.floor(s);
};
/** Smooth noise from 0 to 1. */
export const noise = (x: number, seed = 0) => {
  const i = Math.floor(x);
  return hash(i, seed) + (hash(i + 1, seed) - hash(i, seed)) * ease(x - i);
};
/** Rough, natural ground: a few sizes of noise on top of each other. */
export const ridge = (x: number, seed: number) => noise(x, seed) * 0.55 + noise(x * 2.3, seed + 1) * 0.28 + noise(x * 5.1, seed + 2) * 0.12 + noise(x * 11, seed + 3) * 0.05;
