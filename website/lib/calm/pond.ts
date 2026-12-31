import { clamp, ease, type Field, hash, INK } from "@/lib/dots/field";
import type { BreakIdea, Cue } from "./scene";

/** Seconds between drops, about, and how long a drop's rings can be seen. */
const EVERY = 2;
const LIFE = 9;
/** A drop falls into view this long before it lands. */
const FALL = 0.34;
/** How much longer a row of the pond is than it is wide, so rings come out wide and low. */
const DEPTH = 2.3;

const WATER = "#6386c0";
const SHADE = "#2b477b";

const mix = (a: string, b: string, t: number) => {
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const k = Math.round(clamp(t) * 5) / 5;
  const part = (shift: number) => Math.round(((m >> shift) & 255) + (((n >> shift) & 255) - ((m >> shift) & 255)) * k);
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};
const lit = Array.from({ length: 6 }, (_, i) => mix(WATER, INK.pale, i / 5));
const shaded = Array.from({ length: 6 }, (_, i) => mix(WATER, SHADE, i / 5));

/** The nth drop: when it lands, where (as shares of the pond), and how big it is, from 0.5 to 1. */
function drop(n: number) {
  const x = n % 2 ? 0.56 + 0.38 * hash(n, 2) : 0.06 + 0.38 * hash(n, 2);
  let y = 0.2 + 0.72 * hash(n, 3);
  // Not on the words.
  if (Math.abs(x - 0.5) < 0.27 && Math.abs(y - 0.5) < 0.17) y = y < 0.5 ? 0.27 : 0.76;
  return { at: 0.8 + n * EVERY + (hash(n, 1) - 0.5) * 1.1, x, y, size: 0.5 + 0.5 * hash(n, 4) };
}

/** The drops that land from one time to another. */
function dropsBetween(from: number, to: number) {
  const list = [];
  for (let n = Math.max(0, Math.floor((from - 1.4) / EVERY)); n <= Math.ceil(to / EVERY); n++) {
    const d = drop(n);
    if (d.at >= from && d.at < to) list.push({ ...d, n });
  }
  return list;
}

/** Rows of the pond from the far shore down. They get further apart, and the dots bigger, as they come near. */
function rowsOf(rows: number) {
  const list: { y: number; scale: number }[] = [];
  for (let y = 0.6; y < rows + 1; ) {
    const scale = 0.56 + 0.7 * (y / rows);
    list.push({ y, scale });
    y += scale;
  }
  return list;
}

export const pond: BreakIdea = {
  id: "pond",
  name: "Still water",
  idea: "Drops fall into a still pond, and their rings spread, cross and fade.",
  ground: "#4a6ca4",
  text: "#fff9ec",
  words: "middle",
  loop: "pond",
  tone: "tone-warm",
  cues: (from, to) =>
    dropsBetween(from, to).map(
      (d): Cue => ({
        at: d.at,
        sound: `drop-${1 + Math.floor(hash(d.n, 5) * 6)}`,
        // Far drops are quieter, and big ones lower.
        volume: (0.35 + 0.65 * d.y) * (0.5 + 0.5 * d.size),
        pan: (d.x - 0.5) * 1.5,
        rate: 1.18 - 0.3 * d.size + 0.1 * hash(d.n, 6),
      }),
    ),
  draw(f: Field, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0) return;
    // The rings go on spreading while the scene leaves.
    const now = m.t + m.leave * 2;
    const list = rowsOf(rows);
    const speed = Math.max(9, columns * 0.062);
    const wave = Math.max(8, columns * 0.062);

    const rings = dropsBetween(now - LIFE, now).map((d) => {
      const age = now - d.at;
      const k = list.findIndex((r) => r.y >= d.y * rows);
      const front = speed * age * (1 - 0.028 * age);
      return {
        k: k < 0 ? list.length - 1 : k,
        x: d.x * columns,
        front,
        // The ripples behind the first ring: more of them as it spreads.
        back: wave * (0.95 + 0.3 * age),
        ahead: wave * 0.42,
        height: d.size * ease(age * 3) * Math.exp(-age / 4.2) * (1 - ease((age - LIFE + 2.5) / 2.5)) * 2.1,
      };
    });

    list.forEach(({ y, scale }, k) => {
      const shift = k % 2 ? 0.5 : 0;
      const far = ease(y / (rows * 0.13));
      const near = rings.filter((r) => Math.abs(k - r.k) * DEPTH < r.front + r.ahead * 2.5);
      for (let x = (shift - 1) * scale; x < columns + scale; x += scale) {
        const side = Math.abs(x / columns - 0.5) * 2;
        const edge = 1 - 0.4 * ease((side - 0.6) / 0.4);
        const talk = 1 - 0.35 * ease(1 - Math.abs(x / columns - 0.5) / 0.3) * ease(1 - Math.abs(y / rows - 0.5) / 0.14);

        // How the water slopes here, with every ring that's passing, and how much of that faces the light.
        let slope = 0;
        for (const r of near) {
          const [u, v] = [(x - r.x) / scale, (k - r.k) * DEPTH];
          const away = Math.hypot(u, v) || 1;
          const behind = away - r.front;
          const reach = behind > 0 ? r.ahead : r.back;
          if (behind > r.ahead * 2.5 || behind < -r.back * 2.5) continue;
          const swell = Math.exp(-((behind / reach) ** 2)) * r.height;
          // Rings are tighter at the back of the train than at the front.
          const turn = (behind * (1 - (0.22 * behind) / (r.back * 2.5))) / wave;
          slope += (Math.sin(turn * Math.PI * 2) * swell * (-0.45 * u - 0.9 * v)) / away;
        }
        // The pond is never quite flat: a slow, wide breath under it all.
        slope += 0.1 * Math.sin(x * 0.045 + y * 0.08 + now * 0.35) * Math.sin(y * 0.11 - now * 0.22);

        const light = clamp(Math.abs(slope) * 1.25);
        const step = Math.round(light * 5);
        const size = (0.4 * edge * talk + (slope > 0 ? 0.52 : 0.42) * light * (0.5 + 0.5 * talk)) * scale * far;
        dot(x, y, size * dim, slope > 0 ? lit[step] : shaded[step]);
      }
    });

    // Each drop, falling: a bead that lengthens as it comes, and a small one thrown back up.
    for (const d of dropsBetween(now - 0.5, now + FALL)) {
      const until = d.at - now;
      const near = 0.5 + 0.8 * d.y;
      const [x, y] = [d.x * columns, d.y * rows];
      if (until > 0) {
        const gone = 1 - until / FALL;
        const above = rows * 0.2 * near * (1 - gone * gone);
        for (let i = 0; i < 4; i++) dot(x, y - above - i * 0.62 * near, near * d.size * (1.15 - i * 0.26) * ease(gone * 2.5) * dim, INK.pale);
      } else {
        const up = -until / 0.5;
        dot(x, y - Math.sin(up * Math.PI) * 4.2 * near * d.size, near * d.size * 0.95 * (1 - ease((up - 0.55) / 0.45)) * dim, INK.pale);
      }
    }
  },
};
