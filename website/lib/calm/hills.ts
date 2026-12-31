import { clamp, ease, type Field, INK, noise, ridge } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

const STEPS = 8;
const mix = (a: string, b: string, t: number) => {
  const k = Math.round(clamp(t) * STEPS) / STEPS;
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

/** Six ridges, the farthest first. Where each crest sits, how rough it is, how big its dots end up, its colour. */
const FAR = "#b4c9f1";
const RIDGES = [
  { at: 0.54, rise: 0.11, rough: 1.5, dots: 0.82, color: FAR },
  { at: 0.62, rise: 0.12, rough: 1.5, dots: 0.5, color: mix(FAR, INK.leaf, 0.2) },
  { at: 0.7, rise: 0.13, rough: 1.8, dots: 0.4, color: mix(FAR, INK.leaf, 0.4) },
  { at: 0.79, rise: 0.14, rough: 2.1, dots: 0.32, color: mix(FAR, INK.leaf, 0.6) },
  { at: 0.89, rise: 0.15, rough: 2.4, dots: 0.26, color: mix(FAR, INK.leaf, 0.8) },
  { at: 1, rise: 0.16, rough: 2.8, dots: 0.2, color: INK.leaf },
];
const SETTLE = 7;

let kept: { key: string; tops: number[][] } = { key: "", tops: [] };
/** Where each crest sits in each column. It never changes, so it's worked out once for a size. */
function crests({ columns, rows }: Field) {
  const key = `${columns} ${rows}`;
  if (kept.key === key) return kept.tops;
  const tops = RIDGES.map((r, k) => {
    const line: number[] = [];
    for (let x = 0; x < columns; x++) line.push(rows * (r.at - r.rise * (ridge((x / columns) * r.rough * 3 + k * 9, k * 5 + 2) - 0.5) * 2));
    return line;
  });
  // A ridge never climbs above the one behind it.
  for (let k = 1; k < tops.length; k++) for (let x = 0; x < columns; x++) tops[k][x] = Math.max(tops[k][x], tops[k - 1][x] + 1.5);
  kept = { key, tops };
  return tops;
}

export const hills: BreakIdea = {
  id: "hills",
  name: "Far hills",
  idea: "Morning haze over six ridges. The near ones fade, so your eyes go to the farthest, where the sun is coming up.",
  ground: "#52658e",
  text: "#fff9ec",
  words: "upper",
  loop: "hills",
  tone: "tone-air",
  draw(f, m) {
    const { columns, rows, time, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;
    const tops = crests(f);
    const settled = ease(m.t / SETTLE);

    // The sun, behind the farthest ridge: it only shows above the crest, and it climbs as the time goes.
    const radius = rows * 0.055;
    const sunX = Math.floor(columns * 0.68);
    const sunY = tops[0][sunX] + radius * 0.5 - m.done * radius * 2.1;
    for (let y = Math.max(0, Math.floor(sunY - radius - 1)); y < rows * 0.9; y++)
      for (let x = Math.max(0, Math.floor(sunX - radius - 1)); x <= Math.min(columns - 1, sunX + radius + 1); x++) {
        const size = 0.84 * clamp(radius - Math.hypot(x - sunX, y - sunY) + 0.5) * clamp(tops[0][x] - y + 0.5);
        if (size > 0.04) dot(x, y, size * dim, INK.sun);
      }

    // Each ridge fills down to the crest in front of it, fading as it goes.
    RIDGES.forEach((r, k) => {
      const size = r.dots + (0.74 - r.dots) * (1 - settled);
      for (let x = 0; x < columns; x++) {
        const top = tops[k][x];
        const end = k + 1 < RIDGES.length ? tops[k + 1][x] + 1 : rows;
        // Mist in the valley, drifting very slowly along the foot of each ridge.
        const mist = 0.15 + 0.85 * noise(x * 0.028 - time * 0.12 * (k % 2 ? 1 : -1) + k * 13, k + 40);
        for (let y = Math.max(0, Math.floor(top - 1)); y < end; y++) {
          const edge = clamp(y - top + 0.5);
          const down = (y - top) / Math.max(1, end - top);
          const clear = 1 - 0.7 * mist * ease((down - 0.25) / 0.6);
          const s = size * edge * (1 - 0.8 * down) * clear * dim;
          if (s > 0.04) dot(x, y, s, r.color);
        }
      }
    });
  },
};
