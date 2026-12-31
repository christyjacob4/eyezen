import { clamp, ease, hash, INK, noise } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

const mix = (a: string, b: string, t: number, steps = 8) => {
  const k = Math.round(clamp(t) * steps) / steps;
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

const DEEP = "#7a3b32";
const RED = "#c2606a";
const WARM = "#ee8d6b";
/** Deep ember red, up through warm, to sun yellow: a few flat steps for each stretch. */
const heat = (h: number) => (h < 0.4 ? mix(DEEP, RED, h / 0.4, 3) : h < 0.75 ? mix(RED, WARM, (h - 0.4) / 0.35, 3) : mix(WARM, INK.sun, (h - 0.75) / 0.25, 3));
const TREES = mix(INK.ink, INK.deep, 0.18);
const LOG = "#4a2f28";
const LOG_LIT = "#80523f";
const LOG_LOW = "#38231f";
const STONE = "#2f3d36";
const STONE_LIT = "#425249";
const SPARKS = 5;

/** How much a cell is inside a flame: 1 well inside, 0 outside, smooth across the outline. `up` is the height above the flame's foot. */
function inside(side: number, up: number, half: number, tall: number, lean: number) {
  const u = clamp(up / tall);
  // Narrow at the foot, widest a third of the way up, and pointed at the tip.
  const width = half * (0.5 + 0.5 * ease(u / 0.32)) * (1 - u ** 1.8) ** 0.95;
  const across = Math.abs(side - lean * u ** 1.5);
  // Past the tip, the distance is to the tip itself.
  const gap = up > tall ? Math.hypot(across, up - tall) : up < 0 ? Math.hypot(across, up) : across - width;
  return clamp(0.5 - gap / 1.6);
}

const FLAMES = [
  { at: -0.5, half: 3.6, tall: 0.12, period: 7.3 },
  { at: -0.12, half: 4.4, tall: 0.17, period: 8.6 },
  { at: 0.26, half: 4, tall: 0.14, period: 6.4 },
  { at: 0.58, half: 3.2, tall: 0.1, period: 7.9 },
];

export const embers: BreakIdea = {
  id: "embers",
  name: "Embers",
  idea: "A small campfire burning low in the dark, with a spark now and then and a soft crackle.",
  ground: "#17211c",
  text: "#fff9ec",
  words: "upper",
  loop: "embers",
  tone: "tone-night",
  draw(f, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;
    const t = m.t;
    const cx = columns * 0.5;
    const floor = rows * 0.86;
    const my = rows * 0.79;
    const mx = columns * 0.095;
    const mh = rows * 0.05;
    // How much fire is left: it settles all the way through the break.
    const fire = 1 - 0.4 * ease(m.done);

    // Far off, a hint of tree tops.
    const line = rows * 0.5;
    for (let x = 0; x < columns; x++) {
      const tree = Math.floor(x / 7);
      const across = 1 - Math.abs(((x / 7) % 1) * 2 - 1);
      const top = line - (2 + 6 * hash(tree, 9)) * (0.3 + 0.7 * across);
      const shade = 0.5 + 0.5 * Math.min(1, (1 - Math.abs(x / columns - 0.5) * 2) * 2);
      for (let y = Math.max(0, Math.floor(top)); y < line + 2; y++) dot(x, y, 0.36 * dim * shade, TREES);
    }

    // The glow on the ground: a wide low oval of tiny warm dots, and a smaller round one behind the flames.
    const oval = (ox: number, oy: number, rx: number, ry: number, strength: number) => {
      for (let y = Math.max(0, Math.floor(oy - ry)); y <= Math.min(rows - 1, Math.ceil(oy + ry)); y++)
        for (let x = Math.max(0, Math.floor(ox - rx)); x <= Math.min(columns - 1, Math.ceil(ox + rx)); x++) {
          const away = Math.hypot((x - ox) / rx, (y - oy) / ry);
          if (away >= 1) continue;
          const near = (1 - away) ** 1.4;
          const breath = 0.9 + 0.1 * Math.sin(t * 0.3 + x * 0.04);
          dot(x, y, (0.16 + 0.5 * near) * strength * fire * breath * dim, near > 0.6 ? mix(DEEP, RED, (near - 0.6) / 0.4, 2) : mix(INK.ink, DEEP, near / 0.6 * 0.9 + 0.1));
        }
    };
    oval(cx, floor - 1, columns * 0.36 * (0.7 + 0.3 * fire), rows * 0.09, 1);
    oval(cx, my - rows * 0.05, columns * 0.12, rows * 0.17, 0.55);

    // The mound of coals: full dots at the heart, thinner at the edge, each breathing on its own.
    const glow = (x: number, y: number) => {
      const away = Math.hypot((x - cx) / mx, (y - my) / mh);
      if (away >= 1) return 0;
      const slow = noise(x * 0.3 + t * 0.1, 3 + y) * 0.5 + noise(y * 0.5 - t * 0.08, 11 + x * 0.1) * 0.5;
      const breath = 0.5 + 0.5 * Math.sin(t * 0.42 + hash(x, y) * 6.28);
      return (1 - away) ** 0.6 * (0.45 + 0.55 * (0.5 * slow + 0.5 * breath)) * (0.7 + 0.3 * fire);
    };
    for (let y = Math.floor(my - mh); y <= Math.ceil(my + mh); y++)
      for (let x = Math.floor(cx - mx); x <= Math.ceil(cx + mx); x++) {
        const h = glow(x, y);
        if (h > 0.03) dot(x, y, (0.2 + 0.8 * ease(h * 1.5)) * dim, heat(h));
      }

    // Soft low tongues of flame over the coals: tall and rounded with a pointed tip, each swaying and stretching in its own time.
    const foot = my - mh * 0.35;
    const tongues = FLAMES.map((fl, i) => {
      const turn = (t / fl.period) * Math.PI * 2 + i * 2.1;
      return {
        side: cx + fl.at * mx * 1.1,
        half: fl.half * (columns / 160) * (0.9 + 0.1 * Math.sin(turn * 0.7)),
        tall: rows * fl.tall * fire * (0.88 + 0.12 * Math.sin(turn)),
        lean: 2.8 * Math.sin(turn + 1),
      };
    });
    const top = foot - rows * 0.2;
    for (let y = Math.floor(top); y <= Math.ceil(foot + 1); y++)
      for (let x = Math.floor(cx - mx * 1.1); x <= Math.ceil(cx + mx * 1.1); x++) {
        let outer = 0;
        let core = 0;
        for (const fl of tongues) {
          outer = Math.max(outer, inside(x - fl.side, foot - y, fl.half, fl.tall, fl.lean));
          core = Math.max(core, inside(x - fl.side, foot - y - 0.5, fl.half * 0.42, fl.tall * 0.55, fl.lean * 0.6));
        }
        if (outer > 0.02) dot(x, y, 0.9 * outer * dim, core > 0.35 ? INK.sun : outer < 0.4 ? RED : WARM);
      }

    // Two logs crossing under the fire, seen from the front, each with a lit upper edge.
    const logs = [
      [-1.2, 0, 0.8, -0.6],
      [1.2, 0, -0.8, -0.6],
    ];
    for (const [sx, sy, ex, ey] of logs) {
      const [x0, y0, x1, y1] = [cx + sx * mx, floor + sy, cx + ex * mx, my + mh * 0.9 + ey * mh * 0.5];
      const length = Math.hypot(x1 - x0, y1 - y0);
      const [nx, ny] = [-(y1 - y0) / length, (x1 - x0) / length];
      // The normal that points up the screen.
      const up = ny < 0 ? 1 : -1;
      for (let s = 0; s <= length; s += 0.7) {
        const p = s / length;
        const warm = clamp(1 - Math.hypot((x0 + (x1 - x0) * p - cx) / mx, (y0 + (y1 - y0) * p - my) / (mh * 2)) * 0.8);
        for (let w = -1.3; w <= 1.31; w += 0.87) {
          const side = w * up;
          const color = side < -0.8 ? LOG_LIT : side > 0.8 ? LOG_LOW : LOG;
          dot(x0 + (x1 - x0) * p + nx * up * w, y0 + (y1 - y0) * p + ny * up * w, 0.92 * dim, mix(color, DEEP, warm * 0.45, 4));
        }
      }
    }

    // A few round stones along the front, dark grey-green.
    for (let k = 0; k < 7; k++) {
      const spread = (k - 3) / 3;
      const sx = cx + spread * mx * 1.6 + (hash(k, 2) - 0.5) * 2;
      const sy = floor + 2 - 2.5 * (1 - spread * spread) * -1 - 2 * spread * spread;
      const [rx, ry] = [1.5 + 1.1 * hash(k, 3), 1.1 + 0.5 * hash(k, 4)];
      for (let y = Math.floor(sy - ry - 1); y <= Math.ceil(sy + ry + 1); y++)
        for (let x = Math.floor(sx - rx - 1); x <= Math.ceil(sx + rx + 1); x++) {
          const cover = clamp(0.5 - (Math.hypot((x - sx) / rx, (y - sy) / ry) - 1) * rx * 0.6);
          if (cover > 0.02) dot(x, y, 0.95 * cover * dim, y < sy - ry * 0.3 ? STONE_LIT : STONE);
        }
    }

    // Sparks: each rises slowly, sways, shrinks and goes out, then another one begins elsewhere.
    for (let i = 0; i < SPARKS; i++) {
      const life = 9 + 4 * hash(i, 1);
      const period = life + 1 + 5 * hash(i, 2);
      const now = t + period * hash(i, 3);
      const seed = i * 17 + Math.floor(now / period);
      const u = (now % period) / life;
      if (u >= 1) continue;
      const x = cx + (hash(seed, 4) - 0.5) * mx * 1.2 + Math.sin(u * 5 + seed) * (1 + 3 * u) + (hash(seed, 5) - 0.5) * columns * 0.05 * u;
      const y = foot - rows * 0.06 - u * rows * (0.2 + 0.1 * hash(seed, 6));
      const size = 0.8 * ease(u / 0.1) * (1 - 0.85 * u) * (0.6 + 0.4 * fire) * dim;
      dot(x, y, size, u < 0.35 ? INK.sun : u < 0.7 ? WARM : RED);
    }
  },
};
