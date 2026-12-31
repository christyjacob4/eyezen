import { clamp, ease, hash, INK, noise, ridge } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

const STEPS = 8;
const mix = (a: string, b: string, t: number) => {
  const k = Math.round(clamp(t) * STEPS) / STEPS;
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

const TREES = mix(INK.ink, INK.deep, 0.32);
const HALO = mix(INK.ink, INK.sun, 0.55);
/** Three layers of grass, the farthest first: where the ground starts, how tall, the spacing, colours, dot size. */
const GRASS = [
  { base: 0.8, tall: 0.1, gap: 2.2, color: mix(INK.ink, INK.deep, 0.45), tip: mix(INK.ink, INK.deep, 0.65), size: 0.5 },
  { base: 0.87, tall: 0.11, gap: 2.4, color: mix(INK.ink, INK.deep, 0.68), tip: mix(INK.ink, INK.deep, 0.9), size: 0.66 },
  { base: 0.94, tall: 0.1, gap: 2.7, color: mix(INK.ink, INK.deep, 0.8), tip: mix(INK.ink, INK.deep, 0.95), size: 0.72 },
];
const FLIES = 12;

/** Dimmer towards the left and right edges. */
const edge = (x: number, columns: number) => 0.55 + 0.45 * Math.min(1, (1 - Math.abs(x / columns - 0.5) * 2) * 2.2);

export const fireflies: BreakIdea = {
  id: "fireflies",
  name: "Fireflies",
  idea: "A dark meadow, a slow breeze, and a few fireflies that glow and fade.",
  ground: "#17211c",
  text: "#fff9ec",
  words: "upper",
  loop: "fireflies",
  tone: "tone-night",
  draw(f, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;
    const t = m.t;

    // Trees far behind: small dark pointed tops that thin out downwards until they meet the grass.
    const line = rows * 0.62;
    const meet = rows * 0.82;
    for (let x = 0; x < columns; x++) {
      const tree = Math.floor(x / 6);
      const across = 1 - Math.abs(((x / 6) % 1) * 2 - 1);
      const top = line - (3 + 7 * hash(tree, 5)) * (0.35 + 0.65 * across) - 3 * ridge(x * 0.03, 4);
      for (let y = Math.max(0, Math.floor(top)); y < meet; y++) {
        const thin = 1 - 0.92 * ease((y - line) / (meet - line));
        dot(x, y, 0.52 * thin * dim * edge(x, columns), TREES);
      }
    }

    // A breeze that passes now and then: a slow wave going across, mostly calm between.
    const breeze = (x: number) => clamp((noise(t * 0.07 - (x / columns) * 1.6, 7) - 0.5) * 3);
    const sway = (x: number, k: number) => Math.sin(x * 0.05 - t * 0.5 + k) * 0.25 + breeze(x) * 0.9;

    const blades = (k: number) => {
      const l = GRASS[k];
      const ground = (x: number) => rows * l.base - (ridge(x * 0.016 + k * 9, k * 13) - 0.4) * rows * 0.05;
      const below = k === 2 ? rows : rows * GRASS[k + 1].base + 3;
      for (let x = 0; x < columns; x++) {
        const shade = edge(x, columns);
        for (let y = Math.floor(ground(x)); y < below; y++) dot(x, y, l.size * dim * shade * (y > ground(x) + 6 ? 0.8 : 1), l.color);
      }
      for (let j = -2; j * l.gap < columns + 2; j++) {
        const root = (j + hash(j, k * 7) * 0.9) * l.gap;
        const tall = rows * l.tall * (0.3 + 0.7 * hash(j, k * 7 + 1) ** 1.5) * (0.7 + 0.5 * noise(root * 0.05, k * 3 + 2));
        const lean = (hash(j, k * 7 + 2) - 0.5) * 0.6 + sway(root, k);
        const base = ground(root);
        for (let up = 0; up < tall; up += 0.95) {
          const u = up / tall;
          const x = root + lean * tall * u ** 1.8 * 0.5;
          const y = base - up;
          dot(x, y, l.size * (1 - 0.6 * u) * dim * edge(x, columns), u > 0.7 ? l.tip : l.color);
        }
      }
    };
    blades(0);
    blades(1);

    // Fireflies: each glows for four to six seconds, then rests, on its own beat.
    for (let i = 0; i < FLIES; i++) {
      const glowFor = 4 + 2 * hash(i, 1);
      const period = glowFor + 1 + 4 * hash(i, 2);
      const u = ((t + period * hash(i, 3)) % period) / glowFor;
      if (u >= 1) continue;
      const glow = Math.sin(Math.PI * u) ** 2 * dim;
      const home = [columns * (0.1 + 0.8 * hash(i, 4)), rows * (0.43 + 0.35 * hash(i, 5))];
      const x = home[0] + Math.sin(t * (0.12 + 0.1 * hash(i, 6)) + i * 2) * columns * 0.04 + Math.sin(t * 0.31 + i) * 1.2;
      const y = home[1] + Math.cos(t * (0.1 + 0.08 * hash(i, 7)) + i * 3) * rows * 0.03;
      // A soft glow: every cell near it gets a dot that shrinks smoothly with distance.
      for (let gy = Math.floor(y - 3.5); gy <= Math.ceil(y + 3.5); gy++)
        for (let gx = Math.floor(x - 3.5); gx <= Math.ceil(x + 3.5); gx++) {
          const near = 1 - Math.hypot(gx - x, gy - y) / 3.6;
          if (near > 0) dot(gx, gy, Math.min(1, 1.15 * near ** 1.7) * glow, mix(HALO, INK.sun, (near - 0.25) / 0.5));
        }
    }

    blades(2);
  },
};
