import { clamp, ease, type Field, hash, INK, ridge } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

const STEPS = 8;
const mix = (a: string, b: string, t: number) => {
  const k = Math.round(clamp(t) * STEPS) / STEPS;
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

const GROUND = "#566f9b";

/** Three depths of flakes: how many per 180 columns, how fast (rows a second), their radius in cells,
 *  how far they sway, their colour, and how far down the slope they get before they melt into it. */
const DEPTHS = [
  { count: 44, speed: 1.5, radius: 0.65, sway: 1.5, color: mix(GROUND, INK.cream, 0.7), land: 0 },
  { count: 26, speed: 2.4, radius: 1.05, sway: 2.5, color: mix(GROUND, INK.cream, 0.9), land: 0.25 },
  { count: 12, speed: 3.6, radius: 1.6, sway: 3.5, color: INK.cream, land: 0.55 },
];
/** Two soft hills, the far one first: where the crest sits, its colour, how big its dots are. */
const HILLS = [
  { at: 0.72, color: mix(GROUND, INK.pale, 0.35), size: 0.6 },
  { at: 0.85, color: mix(GROUND, INK.pale, 0.7), size: 0.78 },
];
/** Pines: where across, which hill, and how tall (a share of the rows). */
const PINES = [
  { across: 0.2, hill: 1, tall: 0.15 },
  { across: 0.27, hill: 0, tall: 0.1 },
  { across: 0.79, hill: 1, tall: 0.12 },
];

let kept: { key: string; tops: number[][] } = { key: "", tops: [] };
/** Where each hill's crest sits in each column, worked out once for a size. */
function crests({ columns, rows }: Field) {
  const key = `${columns} ${rows}`;
  if (kept.key === key) return kept.tops;
  const tops = HILLS.map((h, k) => {
    const line: number[] = [];
    for (let x = 0; x < columns; x++) line.push(rows * (h.at - 0.1 * (ridge((x / columns) * 2.2 + k * 4, k * 5 + 21) - 0.5) * 2));
    return line;
  });
  for (let x = 0; x < columns; x++) tops[1][x] = Math.max(tops[1][x], tops[0][x] + 2);
  kept = { key, tops };
  return tops;
}

export const snow: BreakIdea = {
  id: "snow",
  name: "First snow",
  idea: "Big slow flakes over a white hill and three small pines.",
  ground: GROUND,
  text: "#fff9ec",
  words: "upper",
  loop: "snow",
  tone: "tone-air",
  draw(f, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;
    const mid = columns / 2;
    const side = (x: number) => 1 - 0.5 * ease((Math.abs(x - mid) / mid - 0.55) / 0.45);
    // The snow gathers: both crests rise a little as the time goes.
    const tops = crests(f).map((line, k) => line.map((y) => y - m.done * rows * (k ? 0.02 : 0.012)));

    // The hills, nearest last. Dots shrink down the slope so the foot is soft.
    HILLS.forEach((h, k) => {
      for (let x = 0; x < columns; x++) {
        const top = tops[k][x];
        const end = k + 1 < HILLS.length ? tops[k + 1][x] + 1 : rows;
        for (let y = Math.max(0, Math.floor(top - 1)); y < end; y++) {
          const down = clamp((y - top) / Math.max(1, end - top));
          const s = h.size * clamp(y - top + 0.5) * (1 - 0.3 * down) * dim;
          if (s > 0.04) dot(x, y, s, h.color);
        }
      }
      // Pines stand on their hill.
      PINES.filter((p) => p.hill === k).forEach((p) => {
        const cx = Math.floor(columns * p.across);
        const base = tops[k][cx] + 2;
        const tall = rows * p.tall;
        const color = k ? INK.ink : mix(INK.ink, GROUND, 0.35);
        for (let y = Math.max(0, Math.floor(base - tall - 1)); y <= Math.min(rows - 1, base + 1); y++) {
          const up = (base - y) / tall;
          if (up < -0.05 || up > 1.05) continue;
          // Three tiers, each wider at its foot.
          const tier = (up * 3) % 1;
          const half = up > 0.12 ? tall * 0.36 * (1 - up * 0.7) * (0.5 + 0.5 * (1 - tier)) : 0.5;
          for (let x = Math.floor(cx - half - 1); x <= Math.ceil(cx + half + 1); x++) {
            const s = 0.9 * clamp(half - Math.abs(x - cx) + 0.5) * clamp(1 - (up - 0.95) * 10) * dim;
            if (s > 0.04 && x >= 0 && x < columns) dot(x, y, s, color);
          }
        }
      });
    });

    const scale = columns / 180;
    DEPTHS.forEach((layer, d) => {
      const count = Math.round(layer.count * scale);
      const margin = layer.radius + 2;
      const range = rows + margin * 2;
      for (let i = 0; i < count; i++) {
        const seed = d * 1000 + i;
        const at = m.t * layer.speed + hash(seed, 1) * range;
        const cycle = Math.floor(at / range);
        const y = at - cycle * range - margin;
        const x = hash(seed, cycle + 3) * columns + layer.sway * Math.sin(m.t * (0.35 + 0.35 * hash(seed, 4)) + hash(seed, 5) * 6.28);
        const cx = clamp(Math.floor(x), 0, columns - 1);
        const front = tops[1][cx];
        const end = front + (rows - front) * layer.land;
        const melt = clamp((end - y) / 4) * ease((y + margin) / 6);
        if (melt <= 0) continue;
        // Behind the words the flakes thin out.
        const quiet = y < rows * 0.4 ? 1 - 0.4 * ease(1 - Math.abs(x - mid) / (columns * 0.3)) : 1;
        const power = melt * quiet * side(x) * dim * 0.9;
        for (let yy = Math.max(0, Math.floor(y - layer.radius - 1)); yy <= Math.min(rows - 1, Math.ceil(y + layer.radius + 1)); yy++)
          for (let xx = Math.max(0, Math.floor(x - layer.radius - 1)); xx <= Math.min(columns - 1, Math.ceil(x + layer.radius + 1)); xx++) {
            const s = power * clamp(layer.radius - Math.hypot(xx + 0.5 - x, yy + 0.5 - y) + 0.5);
            if (s > 0.04) dot(xx, yy, s, layer.color);
          }
      }
    });
  },
};
