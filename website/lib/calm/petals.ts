import { clamp, ease, hash, INK } from "@/lib/dots/field";
import type { BreakIdea, Cue } from "./scene";

const PINK = "#f3b8c4";
const ROSE = "#e88fa3";

/** A blossoming branch reaching in from the top left: points along each limb as shares of the screen, with its width in cells at the start and the end. */
const LIMBS = [
  { from: [-0.02, 0.09], to: [0.1, 0.14], width: [2.6, 2] },
  { from: [0.1, 0.14], to: [0.22, 0.2], width: [2, 1.5] },
  { from: [0.22, 0.2], to: [0.33, 0.2], width: [1.5, 1] },
  { from: [0.33, 0.2], to: [0.39, 0.27], width: [1, 0.6] },
  { from: [0.1, 0.14], to: [0.15, 0.05], width: [1.3, 0.8] },
  { from: [0.15, 0.05], to: [0.22, 0.01], width: [0.8, 0.5] },
  { from: [0.22, 0.2], to: [0.26, 0.3], width: [1.2, 0.7] },
  { from: [0.26, 0.3], to: [0.25, 0.35], width: [0.7, 0.5] },
  { from: [0.33, 0.2], to: [0.37, 0.12], width: [1, 0.6] },
  { from: [0.37, 0.12], to: [0.45, 0.1], width: [0.6, 0.5] },
];

/** Blossoms: where, how big (in cells, at the scale of a 115 row screen) and which pink. */
const BLOSSOMS = [
  { at: [0.09, 0.12], size: 3.4, rose: 0 },
  { at: [0.15, 0.05], size: 3, rose: 1 },
  { at: [0.21, 0.02], size: 2.6, rose: 0 },
  { at: [0.19, 0.17], size: 3.6, rose: 1 },
  { at: [0.28, 0.18], size: 3.2, rose: 0 },
  { at: [0.26, 0.28], size: 3, rose: 0 },
  { at: [0.25, 0.35], size: 2.6, rose: 1 },
  { at: [0.38, 0.26], size: 3.2, rose: 0 },
  { at: [0.37, 0.12], size: 3, rose: 1 },
  { at: [0.44, 0.1], size: 2.6, rose: 0 },
  { at: [0.04, 0.1], size: 2.6, rose: 1 },
];

/** Where petals can settle to, as shares of the width. The middle is left alone, for the words. */
const LANES = [0.06, 0.15, 0.23, 0.78, 0.87, 0.95];
const PETALS = 7;
const FALL = 44;
const CYCLE_SECONDS = FALL * 1.2;

/** The nth note of a wind chime far off, every eight seconds or so, sometimes with a second close behind. */
function chimes(from: number, to: number) {
  const list: Cue[] = [];
  for (let n = Math.max(0, Math.floor((from - 6) / 8)); n <= Math.ceil(to / 8); n++)
    for (let k = 0; k < (hash(n, 51) > 0.55 ? 2 : 1); k++) {
      const at = 3 + n * 8 + (hash(n, 52) - 0.5) * 4 + k * (0.5 + 0.6 * hash(n, 53));
      if (at >= from && at < to)
        list.push({ at, sound: `chime-${1 + Math.floor(hash(n * 2 + k, 54) * 5)}`, volume: (0.4 + 0.3 * hash(n, 55)) * (k ? 0.6 : 1), pan: 0.6 * hash(n, 56), rate: 1 });
    }
  return list.sort((a, b) => a.at - b.at);
}

export const petals: BreakIdea = {
  id: "petals",
  name: "Falling petals",
  idea: "A branch in blossom. Now and then a petal lets go and drifts down.",
  ground: "#67586d",
  text: "#fff9ec",
  words: "middle",
  loop: "petals",
  cues: chimes,
  tone: "tone-air",
  draw(f, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;
    const scale = Math.min(columns / 180, rows / 115);
    const t = m.t;

    // The branch, in ink. Each cell is covered by how far it sits inside the limb. `wood` is how much, by cell.
    const wood = new Map<number, number>();
    for (const limb of LIMBS) {
      const ax = limb.from[0] * columns;
      const ay = limb.from[1] * rows;
      const bx = limb.to[0] * columns;
      const by = limb.to[1] * rows;
      const dx = bx - ax;
      const dy = by - ay;
      const reach = Math.max(limb.width[0], limb.width[1]) * scale + 1;
      for (let y = Math.max(0, Math.floor(Math.min(ay, by) - reach)); y <= Math.min(rows - 1, Math.ceil(Math.max(ay, by) + reach)); y++)
        for (let x = Math.max(0, Math.floor(Math.min(ax, bx) - reach)); x <= Math.min(columns - 1, Math.ceil(Math.max(ax, bx) + reach)); x++) {
          const along = clamp(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy));
          const away = Math.hypot(x - (ax + dx * along), y - (ay + dy * along));
          const half = (limb.width[0] + (limb.width[1] - limb.width[0]) * along) * scale * 0.5;
          const inside = clamp(half - away + 0.5);
          if (inside <= 0.02) continue;
          dot(x, y, 0.9 * inside * dim, INK.ink);
          wood.set(y * columns + x, Math.max(0.9 * inside, wood.get(y * columns + x) ?? 0));
        }
    }

    // The blossoms: five rounded petals round a darker heart, swaying a little.
    BLOSSOMS.forEach((b, i) => {
      const cx = b.at[0] * columns + 0.5 * scale * Math.sin(t * 0.13 + i * 1.7);
      const cy = b.at[1] * rows + 0.4 * scale * Math.sin(t * 0.11 + i * 2.3);
      const r = b.size * 1.3 * scale;
      const turn = i * 0.9;
      for (let y = Math.floor(cy - r - 2); y <= Math.ceil(cy + r + 2); y++)
        for (let x = Math.floor(cx - r - 2); x <= Math.ceil(cx + r + 2); x++) {
          if (x < 0 || y < 0 || x >= columns || y >= rows) continue;
          const away = Math.hypot(x - cx, y - cy);
          const lobes = 0.78 + 0.22 * Math.cos(5 * (Math.atan2(y - cy, x - cx) + turn));
          const inside = clamp(r * lobes - away + 0.5);
          if (inside <= 0.02) continue;
          const heart = away < r * 0.3;
          const size = (heart ? 0.7 : 0.95) * inside;
          // The edge of a flower goes behind the wood, not on it as a smaller dot.
          if (size < (wood.get(y * columns + x) ?? 0)) continue;
          dot(x, y, size * dim, heart ? INK.ink : b.rose ? ROSE : PINK);
        }
    });

    // Petals that let go: each one waits, drops from a blossom, slides to a quiet lane and turns as it falls.
    const first = BLOSSOMS.length;
    for (let n = 0; n < PETALS; n++) {
      const clock = t / CYCLE_SECONDS + n / PETALS;
      const round = Math.floor(clock);
      const life = (clock - round) * 1.2;
      if (life >= 1) continue;
      const seed = n * 17 + round * 5.3;
      const from = BLOSSOMS[Math.floor(hash(seed, 1) * first)];
      const lane = LANES[(n + (round % 2) * 3) % LANES.length] + (hash(seed, 2) - 0.5) * 0.05;
      const slide = ease(life * 1.5);
      const px = (from.at[0] + (lane - from.at[0]) * slide) * columns + Math.sin(life * 9 + seed) * 4 * scale * ease(life * 6);
      const start = from.at[1] * rows + 5 * scale;
      const py = start + (rows * 1.04 - start) * life;
      // Quiet where the words sit, and growing out of the blossom at the start.
      const middle = ease((0.34 - Math.abs(px / columns - 0.5)) / 0.12);
      const grow = ease(life * 12) * (1 - ease((life - 0.94) / 0.06));
      const show = grow * (1 - 0.85 * middle) * dim;
      if (show <= 0.02) continue;

      // Turning: the angle in the picture, and how much of its width we see.
      const spin = life * 4.2 + hash(seed, 3) * 6.28;
      const seen = 0.5 + 0.5 * Math.abs(Math.cos(life * 5.5 + hash(seed, 4) * 6.28));
      const long = 2.4 * Math.max(scale, 0.9);
      const wide = long * 0.55 * seen;
      const c = Math.cos(spin);
      const s = Math.sin(spin);
      const dark = seen < 0.72;
      for (let y = Math.floor(py - long - 1); y <= Math.ceil(py + long + 1); y++)
        for (let x = Math.floor(px - long - 1); x <= Math.ceil(px + long + 1); x++) {
          if (x < 0 || y < 0 || x >= columns || y >= rows) continue;
          const u = ((x - px) * c + (y - py) * s) / long;
          const v = ((y - py) * c - (x - px) * s) / wide;
          const out = (Math.hypot(u, v) - 1) * Math.min(long, wide);
          const inside = clamp(0.5 - out);
          if (inside * show > 0.06) dot(x, y, 0.95 * inside * show, dark ? ROSE : PINK);
        }
    }
  },
};
