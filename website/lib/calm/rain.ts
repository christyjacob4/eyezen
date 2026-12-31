import { clamp, ease, type Field, hash, INK, noise, ridge } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

const STEPS = 8;
const mix = (a: string, b: string, t: number) => {
  const k = Math.round(clamp(t) * STEPS) / STEPS;
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

const GROUND = "#22406e";
const WATER = mix(GROUND, INK.sky, 0.2);
const RING_LIGHT = [WATER, mix(WATER, INK.cream, 0.3), mix(WATER, INK.cream, 0.6)];
const SLANT = 0.45;

/** Three depths of rain: how many strokes per 180 columns, how long, how fast (rows a second), how big and bright,
 *  how far down the lake they land (a share of it), and how wide their rings open. */
const DEPTHS = [
  { count: 90, length: 4, speed: 7, size: 0.34, color: mix(GROUND, INK.sky, 0.4), land: [0.02, 0.16], ring: 7 },
  { count: 44, length: 7, speed: 11, size: 0.46, color: mix(GROUND, INK.sky, 0.65), land: [0.16, 0.5], ring: 11 },
  { count: 18, length: 11, speed: 15, size: 0.6, color: mix(INK.sky, INK.cream, 0.4), land: [0.52, 0.95], ring: 17 },
];
/** A ring opens over this many seconds. */
const RING = 1.6;
/** Three far ridges, the farthest first: where the crest sits, its colour, how big its dots are. */
const HILLS = [
  { at: 0.45, color: mix(GROUND, INK.sky, 0.3), size: 0.42 },
  { at: 0.53, color: mix(GROUND, INK.sky, 0.42), size: 0.5 },
  { at: 0.6, color: mix(GROUND, INK.sky, 0.55), size: 0.58 },
];
const SHORE = 0.64;

let kept: { key: string; tops: number[][]; rows: { y: number; scale: number }[] } = { key: "", tops: [], rows: [] };
/** The crests and the rows of the lake, worked out once for a size. Lake rows sit closer together towards the far shore. */
function scenery({ columns, rows }: Field) {
  const key = `${columns} ${rows}`;
  if (kept.key === key) return kept;
  const tops = HILLS.map((h, k) => {
    const line: number[] = [];
    for (let x = 0; x < columns; x++) line.push(rows * (h.at - 0.17 * (ridge((x / columns) * (2 + k * 0.7) + k * 7, k * 5 + 11) - 0.5) * 2));
    return line;
  });
  // A ridge never climbs above the one behind it.
  for (let k = 1; k < tops.length; k++) for (let x = 0; x < columns; x++) tops[k][x] = Math.max(tops[k][x], tops[k - 1][x] + 1.5);
  const lake: { y: number; scale: number }[] = [];
  const shore = rows * SHORE;
  for (let y = shore; y < rows + 1; ) {
    const scale = 0.5 + 0.5 * ((y - shore) / (rows - shore));
    lake.push({ y, scale });
    y += scale;
  }
  kept = { key, tops, rows: lake };
  return kept;
}

type Ring = { x: number; y: number; k: number; radius: number; band: number; flat: number; fade: number };

export const rain: BreakIdea = {
  id: "rain",
  name: "Rain",
  idea: "Fine summer rain on a wide lake, with low hills far behind.",
  ground: GROUND,
  text: "#fff9ec",
  words: "upper",
  loop: "rain",
  tone: "tone-warm",
  draw(f, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;
    const mid = columns / 2;
    // Emptier towards the sides.
    const side = (x: number) => 1 - 0.55 * ease((Math.abs(x - mid) / mid - 0.55) / 0.45);
    const horizon = rows * SHORE;
    const lake = rows - horizon;
    const { tops, rows: lakeRows } = scenery(f);

    // Work out each stroke and ring first.
    const scale = columns / 180;
    const strokes: { layer: (typeof DEPTHS)[number]; x0: number; landY: number; age: number; fall: number }[] = [];
    const rings: Ring[] = [];
    DEPTHS.forEach((layer, d) => {
      const count = Math.round(layer.count * scale);
      for (let i = 0; i < count; i++) {
        const seed = d * 1000 + i;
        const fall = (rows + layer.length) / layer.speed;
        const period = fall + RING + hash(seed, 1) * 3;
        const at = m.t + hash(seed, 2) * period;
        const cycle = Math.floor(at / period);
        const age = at - cycle * period;
        const x0 = hash(seed, cycle + 5) * (columns + 8) - 4;
        const depth = layer.land[0] + (layer.land[1] - layer.land[0]) * hash(seed, cycle + 9);
        const landY = horizon + lake * depth;
        if (age < fall) strokes.push({ layer, x0, landY, age, fall });
        else if (age < fall + RING) {
          const p = (age - fall) / RING;
          // Rings are smaller and flatter far away; they open quickly and slow down.
          const k = lakeRows.findIndex((r) => r.y >= landY);
          const near = 0.5 + 0.5 * depth;
          rings.push({
            x: x0,
            y: landY,
            k: k < 0 ? lakeRows.length - 1 : k,
            radius: 0.3 + layer.ring * (0.55 + 0.45 * depth) * (1 - (1 - p) * (1 - p)),
            band: (0.8 + 1.3 * p) * near,
            flat: 3.2 + 1.6 * (1 - depth),
            fade: ease(p * 8) * (1 - p) * (1 - p),
          });
        }
      }
    });

    // Far hills: three ridges, each fading into mist where it meets the lake.
    HILLS.forEach((r, k) => {
      for (let x = 0; x < columns; x++) {
        const top = tops[k][x];
        const mist = 0.5 + 0.5 * noise(x * 0.03 - m.t * 0.1 * (k % 2 ? 1 : -1) + k * 13, k + 60);
        for (let y = Math.max(0, Math.floor(top - 1)); y < horizon + 1; y++) {
          const down = clamp((y - top) / Math.max(1, horizon - top));
          const clear = (1 - 0.6 * mist * ease((down - 0.3) / 0.7)) * (1 - 0.8 * ease((y - horizon + 7) / 7));
          const s = r.size * clamp(y - top + 0.5) * (1 - down) * (1 - 0.5 * down) * clear * side(x) * dim;
          if (s > 0.04) dot(x, y, s, r.color);
        }
      }
    });

    // The lake: fine rows of small still dots, with the hills faintly mirrored in it.
    lakeRows.forEach(({ y, scale: step }, k) => {
      const d = (y - horizon) / lake;
      const base = (0.2 + 0.2 * d) * step * 1.15;
      const shift = k % 2 ? 0.5 : 0;
      const height = (y - horizon) * 0.85;
      const fadeDown = 1 - ease(d / 0.55);
      for (let x = (shift - 1) * step; x < columns + step; x += step) {
        const cx = clamp(Math.round(x), 0, columns - 1);
        let size = base * (0.9 + 0.1 * noise(x * 0.09 + y * 0.5, 3));
        let color = WATER;
        // The front-most ridge that reaches this high is the one mirrored.
        for (let h = HILLS.length - 1; h >= 0; h--) {
          const reach = horizon - tops[h][cx];
          if (height < reach) {
            const cover = clamp(reach - height) * (1 - 0.9 * (height / reach)) * fadeDown;
            if (cover > 0.05) {
              size += 0.2 * HILLS[h].size * cover * step;
              color = mix(WATER, HILLS[h].color, 0.55);
            }
            break;
          }
        }
        size *= side(x) * dim;
        if (size > 0.04) dot(x, y, size, color);
      }
    });

    // Rings: a thin soft band round a flat ellipse. Dots are sized by how much of the band covers them.
    for (const r of rings) {
      const reach = r.radius + r.band * 2;
      for (let k = Math.max(0, r.k - 12); k < Math.min(lakeRows.length, r.k + 13); k++) {
        const { y, scale: step } = lakeRows[k];
        const dy = (y - r.y) * r.flat;
        if (Math.abs(dy) > reach) continue;
        const shift = k % 2 ? 0.5 : 0;
        const first = Math.ceil((r.x - reach) / step - shift);
        const last = Math.floor((r.x + reach) / step - shift);
        // Where the rows are close together the band can't be thinner than the gap between them.
        const band = Math.max(r.band, r.flat * step * 0.45);
        const base = (0.2 + 0.2 * ((y - horizon) / lake)) * step * 1.15;
        for (let n = first; n <= last; n++) {
          const x = (n + shift) * step;
          if (x < -1 || x > columns) continue;
          const away = Math.abs(Math.hypot(x - r.x, dy) - r.radius) / band;
          if (away >= 1) continue;
          const cover = ease(1 - away) * r.fade;
          const size = (base + 0.75 * step * cover) * side(x) * dim;
          if (cover > 0.04 && size > 0.04) dot(x, y, size, RING_LIGHT[cover > 0.5 ? 2 : 1]);
        }
      }
    }

    // The rain. A stroke's ends sit between rows, so each cell is covered by how much of the stroke is in it.
    for (const { layer, x0, landY, age } of strokes) {
      const head = Math.min(age * layer.speed - layer.length, landY);
      const tail = age * layer.speed - layer.length * 2;
      for (let y = Math.max(0, Math.floor(tail)); y <= Math.floor(head) && y < rows; y++) {
        const cover = clamp(Math.min(y + 1, head) - Math.max(y, tail));
        if (cover <= 0) continue;
        const x = x0 - (landY - (y + 0.5)) * SLANT;
        // Fainter at the top, thinner towards the tail, and quieter behind the words.
        const top = ease((y + 1) / (rows * 0.25));
        const quiet = y < rows * 0.4 ? 1 - 0.55 * ease(1 - Math.abs(x - mid) / (columns * 0.3)) : 1;
        const taper = 0.4 + 0.6 * ((y + 0.5 - tail) / (head - tail + 0.001));
        const s = layer.size * cover * taper * top * quiet * dim;
        const cx = Math.floor(x - 0.5);
        const share = x - 0.5 - cx;
        if (cx >= 0 && cx < columns) dot(cx, y, s * (1 - share) * side(cx), layer.color);
        if (cx + 1 >= 0 && cx + 1 < columns) dot(cx + 1, y, s * share * side(cx + 1), layer.color);
      }
    }
  },
};
