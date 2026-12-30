/**
 * Dot pictures. A scene is a signed distance function; each dot is a small
 * bundle of rays through it. Coverage decides whether the dot is there, its
 * light decides which colour of the material's ramp it takes, and an ordered
 * dither mixes the two nearest colours, so shading reads as printed halftone.
 *
 * Pictures come out as rows of characters, one per dot, "." for no dot. The
 * characters are colour names the page maps to CSS (see components/dots).
 */

export const v = (x, y, z = 0) => [x, y, z];
export const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
export const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
export const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
export const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
export const len = (a) => Math.sqrt(dot(a, a));
export const norm = (a) => mul(a, 1 / (len(a) || 1));
export const clamp = (x, lo = 0, hi = 1) => Math.min(hi, Math.max(lo, x));
export const mix = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, x) => {
  const t = clamp((x - a) / (b - a));
  return t * t * (3 - 2 * t);
};

/** Rotations of a point, in degrees, about the point `c`. */
const turn = (i, j) => (p, deg, c = [0, 0, 0]) => {
  const a = (deg * Math.PI) / 180;
  const q = sub(p, c);
  const out = [...q];
  out[i] = q[i] * Math.cos(a) - q[j] * Math.sin(a);
  out[j] = q[i] * Math.sin(a) + q[j] * Math.cos(a);
  return add(out, c);
};
export const rotZ = turn(0, 1);
export const rotY = turn(2, 0);
export const rotX = turn(1, 2);

// Shapes
export const sphere = (p, c, r) => len(sub(p, c)) - r;
export const ellipsoid = (p, c, r) => {
  const q = sub(p, c);
  const k0 = len([q[0] / r[0], q[1] / r[1], q[2] / r[2]]);
  const k1 = len([q[0] / r[0] ** 2, q[1] / r[1] ** 2, q[2] / r[2] ** 2]);
  return k1 === 0 ? -Math.min(...r) : (k0 * (k0 - 1)) / k1;
};
/** A capsule whose radius runs from ra to rb. */
export const limb = (p, a, b, ra, rb = ra) => {
  const pa = sub(p, a);
  const ba = sub(b, a);
  const h = clamp(dot(pa, ba) / dot(ba, ba));
  return len(sub(pa, mul(ba, h))) - mix(ra, rb, h);
};
export const box = (p, c, half, round = 0) => {
  const q = sub(p, c).map((x, i) => Math.abs(x) - half[i] + round);
  const out = len(q.map((x) => Math.max(x, 0)));
  return out + Math.min(Math.max(...q), 0) - round;
};
/** A disc or tube standing along z. */
export const cylZ = (p, c, r, half, round = 0) => {
  const q = sub(p, c);
  const dx = Math.hypot(q[0], q[1]) - r + round;
  const dz = Math.abs(q[2]) - half + round;
  return Math.min(Math.max(dx, dz), 0) + Math.hypot(Math.max(dx, 0), Math.max(dz, 0)) - round;
};
export const cylY = (p, c, r, half, round = 0) => cylZ([p[0], p[2], p[1]], [c[0], c[2], c[1]], r, half, round);
export const torusZ = (p, c, r, t) => {
  const q = sub(p, c);
  return Math.hypot(Math.hypot(q[0], q[1]) - r, q[2]) - t;
};
/** A smooth line of capsules through points, each `[x, y, z, radius]`. */
export const rope = (p, pts) => {
  let d = Infinity;
  for (let i = 1; i < pts.length; i++) d = Math.min(d, limb(p, pts[i - 1], pts[i], pts[i - 1][3], pts[i][3]));
  return d;
};

export const union = (...ds) => Math.min(...ds);
export const blend = (k, ...ds) =>
  ds.reduce((a, b) => {
    const h = clamp(0.5 + (0.5 * (b - a)) / k);
    return mix(b, a, h) - k * h * (1 - h);
  });
export const cut = (a, b) => Math.max(a, -b);

const BAYER = [
  [0, 8, 2, 10],
  [12, 4, 14, 6],
  [3, 11, 1, 9],
  [15, 7, 13, 5],
].map((row) => row.map((x) => (x + 0.5) / 16));
/** The gentler pattern: checkerboards and quarter tones, as in old newsprint. */
const COARSE = [
  [0.125, 0.625],
  [0.875, 0.375],
];

export const pick = (ramp, t, x, y, fine = false) => {
  const level = clamp(t) * (ramp.length - 1);
  const i = Math.min(ramp.length - 2, Math.floor(level));
  if (ramp.length === 1) return ramp[0];
  const threshold = fine ? BAYER[y & 3][x & 3] : COARSE[y & 1][x & 1];
  return ramp[level - i > threshold ? i + 1 : i];
};

/**
 * Renders a scene to rows of characters.
 *
 * `scene(p)` returns the nearest surface as `[distance, material]`; `ramps`
 * gives each material its colours from shadow to light. `view` is the width of
 * the picture in scene units, centred on `at`, seen after turning the scene by
 * `yaw` and `pitch` degrees.
 */
export function render({
  w,
  h,
  scene,
  ramps,
  view,
  at = [0, 0],
  yaw = 0,
  pitch = 0,
  light = [-0.45, 0.85, 0.55],
  ambient = 0.12,
  gain = 1,
  rays = 3,
  cover = 0.5,
  fine = false,
}) {
  const unit = view / w;
  const L = norm(light);
  const place = (p) => rotX(rotY(p, -yaw), -pitch);
  const field = (p) => scene(place(p));
  const at3 = (p) => field(p)[0];
  const normal = (p) => {
    const e = unit * 0.35;
    return norm([
      at3([p[0] + e, p[1], p[2]]) - at3([p[0] - e, p[1], p[2]]),
      at3([p[0], p[1] + e, p[2]]) - at3([p[0], p[1] - e, p[2]]),
      at3([p[0], p[1], p[2] + e]) - at3([p[0], p[1], p[2] - e]),
    ]);
  };

  const rows = [];
  for (let y = 0; y < h; y++) {
    let row = "";
    for (let x = 0; x < w; x++) {
      let hits = 0;
      const seen = new Map();
      for (let sy = 0; sy < rays; sy++) {
        for (let sx = 0; sx < rays; sx++) {
          const px = at[0] + (x + (sx + 0.5) / rays - w / 2) * unit;
          const py = at[1] - (y + (sy + 0.5) / rays - h / 2) * unit;
          let z = 12;
          for (let i = 0; i < 160 && z > -12; i++) {
            const [d, m] = field([px, py, z]);
            if (d < unit * 0.04) {
              const p = [px, py, z];
              const n = normal(p);
              const lit = ambient + (1 - ambient) * clamp(dot(n, L) * 0.62 + 0.38) * gain;
              hits++;
              const s = seen.get(m) ?? { n: 0, t: 0 };
              s.n++;
              s.t += lit;
              seen.set(m, s);
              break;
            }
            z -= Math.max(d * 0.8, unit * 0.04);
          }
        }
      }
      if (hits < rays * rays * cover) {
        row += ".";
        continue;
      }
      const [material, s] = [...seen].sort((a, b) => b[1].n - a[1].n)[0];
      row += pick(ramps[material], s.t / s.n, x, y, fine);
    }
    rows.push(row);
  }
  return rows;
}

/** Copies `top` onto `rows` at a column and row; "." is see-through, "_" clears. */
export const stamp = (rows, top, x0 = 0, y0 = 0) =>
  rows.map((row, y) => {
    const over = top[y - y0];
    if (!over) return row;
    return [...row]
      .map((c, x) => {
        const o = over[x - x0];
        return o === undefined || o === "." ? c : o === "_" ? "." : o;
      })
      .join("");
  });

export const blank = (w, h) => Array.from({ length: h }, () => ".".repeat(w));

/** A flat picture from a function of the dot's position. */
export const plot = (w, h, fn) =>
  Array.from({ length: h }, (_, y) => Array.from({ length: w }, (_, x) => fn(x, y) || ".").join(""));

/** Dot digits and a few letters, 5 by 7. */
export const GLYPHS = {
  0: ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
  1: ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
  2: ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
  3: ["01110", "10001", "00001", "00110", "00001", "10001", "01110"],
  4: ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
  5: ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
  6: ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
  7: ["11111", "00001", "00010", "00100", "00100", "01000", "01000"],
  8: ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
  9: ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
  "?": ["01110", "10001", "00001", "00110", "00100", "00000", "00100"],
  ":": ["0", "0", "1", "0", "1", "0", "0"],
};
