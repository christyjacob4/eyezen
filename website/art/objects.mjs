import { nearest } from "./cat.mjs";
import { GLYPHS, blend, box, clamp, cut, cylZ, ellipsoid, limb, plot, render, rope, rotX, rotY, rotZ, smooth, stamp, torusZ, union } from "./dots.mjs";

/** The cat from the front, peeking over an edge, paws on it. Its eyes are drawn live by the page. */
export function peekingCat(options = {}) {
  const scene = (p) => {
    const h = rotX(p, -4);
    const m = [Math.abs(h[0]), h[1], h[2]];
    const skull = ellipsoid(h, [0, 0, 0], [1.04, 0.84, 0.82]);
    const cheek = ellipsoid(m, [0.5, -0.3, 0.42], [0.5, 0.38, 0.36]);
    const muzzle = ellipsoid(m, [0.15, -0.38, 0.8], [0.24, 0.19, 0.2]);
    const root = [0.62, 0.46, -0.02];
    const tip = [0.92, 1.34, 0.02];
    const ear = limb([m[0], m[1], m[2] * 1.5], root, tip, 0.44, 0.02);
    const hollow = limb([m[0], m[1], m[2]], [0.64, 0.6, 0.3], [0.86, 1.14, 0.12], 0.2, 0.02);
    const nose = ellipsoid(h, [0, -0.24, 1.0], [0.11, 0.075, 0.08]);
    const body = ellipsoid(h, [0, -1.75, -0.55], [1.25, 1.2, 0.7]);
    const paw = ellipsoid(m, [0.86, -1.28, 1.0], [0.34, 0.24, 0.4]);
    const fur = union(blend(0.08, blend(0.12, skull, cheek, muzzle), ear), body);
    // A white blaze that widens over the muzzle, and white socks.
    const blaze = p[2] > 0.3 && Math.abs(h[0]) < 0.03 + smooth(0.3, -0.34, h[1]) * 0.4 && h[1] < 0.42;
    return nearest([fur, blaze ? "white" : "fur"], [hollow, "hollow"], [paw, "white"], [nose, "nose"]);
  };
  return render({
    w: 74,
    h: 66,
    view: 3.1,
    at: [0, -0.02],
    scene,
    light: [-0.62, 0.95, 0.1],
    ambient: 0,
    ramps: { fur: ["k", "k", "k", "s"], white: ["k", "c", "c", "c", "c"], nose: ["k"], hollow: ["s"] },
    ...options,
  });
}

/** A cat from behind. Its raised tail and the cat under it make a question mark. */
export function questionCat(options = {}) {
  const tail = [];
  // The hook of the question mark, drawn from its open end round and down.
  for (let i = 0; i <= 14; i++) {
    const a = ((200 - i * 16.5) * Math.PI) / 180;
    tail.push([Math.cos(a) * 0.72, 1.9 + Math.sin(a) * 0.72, 0.35, 0.2 + i * 0.004]);
  }
  tail.push([0.14, 1.12, 0.4, 0.25], [0.0, 0.82, 0.46, 0.25], [0.0, 0.42, 0.5, 0.25]);
  const scene = (p) => {
    const m = [Math.abs(p[0]), p[1], p[2]];
    const body = ellipsoid(p, [0, -0.86, 0], [0.8, 0.86, 0.62]);
    const haunch = ellipsoid(m, [0.42, -1.3, 0.12], [0.46, 0.42, 0.46]);
    const head = ellipsoid(p, [0, 0.0, -0.12], [0.6, 0.44, 0.42]);
    const ear = limb([m[0], m[1], m[2] * 1.4], [0.37, 0.2, -0.16], [0.54, 0.74, -0.16], 0.23, 0.02);
    return nearest([union(blend(0.14, body, haunch, head), ear), "fur"], [rope(p, tail), "tail"]);
  };
  return render({
    w: 46,
    h: 80,
    view: 2.6,
    at: [0, 0.5],
    scene,
    light: [-0.65, 0.7, 0.45],
    ambient: 0,
    ramps: { fur: ["k", "k", "k", "s"], tail: ["k", "g", "g", "c"] },
    ...options,
  });
}

export function padlock(options = {}) {
  const scene = (q) => {
    const p = rotY(q, -16);
    const body = box(p, [0, -0.62, 0], [1.0, 0.78, 0.34], 0.16);
    const arch = Math.max(torusZ(p, [0, 0.42, 0], 0.62, 0.17), 0.42 - p[1]);
    const legs = limb([Math.abs(p[0]), p[1], p[2]], [0.62, 0.42, 0], [0.62, -0.1, 0], 0.17);
    const hole = union(cylZ(p, [0, -0.48, 0.34], 0.2, 0.03), box(p, [0, -0.8, 0.34], [0.09, 0.3, 0.03]));
    return nearest([body, "body"], [union(arch, legs), "steel"], [hole, "hole"]);
  };
  return render({
    w: 78,
    h: 76,
    view: 3.1,
    at: [0, -0.06],
    pitch: 12,
    scene,
    light: [-0.6, 0.8, 0.42],
    ambient: 0,
    ramps: { body: ["k", "k", "k", "s"], steel: ["k", "k", "s", "s"], hole: ["y"] },
    ...options,
  });
}

/** An office badge with nobody on it. */
export function blankBadge(options = {}) {
  const scene = (q) => {
    const p = q;
    const slot = box(p, [0, 0.72, 0], [0.24, 0.06, 0.4], 0.05);
    const card = cut(box(p, [0, -0.42, 0], [0.98, 1.36, 0.12], 0.12), slot);
    const band = box(p, [0, 0.22, 0.1], [0.98, 0.09, 0.05]);
    const photo = box(p, [0, -0.52, 0.12], [0.52, 0.56, 0.03], 0.02);
    const line = union(box(p, [0, -1.34, 0.12], [0.52, 0.055, 0.03]), box(p, [0, -1.54, 0.12], [0.3, 0.055, 0.03]));
    const clip = box(p, [0, 0.92, 0.05], [0.13, 0.26, 0.09], 0.05);
    const strap = union(
      limb([p[0], p[1], p[2]], [-0.03, 1.12, 0], [-0.95, 2.6, -0.1], 0.1),
      limb([p[0], p[1], p[2]], [0.03, 1.12, 0], [0.95, 2.6, -0.2], 0.1),
    );
    return nearest([card, "card"], [band, "ink"], [photo, "photo"], [line, "ink"], [clip, "clip"], [strap, "strap"]);
  };
  const rows = render({
    w: 78,
    h: 84,
    view: 3.1,
    at: [0, 0.06],
    pitch: 6,
    scene,
    light: [-0.55, 0.7, 0.6],
    ambient: 0,
    ramps: { card: ["k", "c", "c", "c"], ink: ["k"], photo: ["k"], clip: ["k", "k", "y"], strap: ["g", "g", "k"] },
    ...options,
  });
  const mark = GLYPHS["?"].flatMap((row) => {
    const wide = [...row].map((c) => (c === "1" ? "yyy" : "...")).join("");
    return [wide, wide, wide];
  });
  return stamp(rows, mark, 32, 43);
}

/** An eraser taking a clean stripe out of a field of dots. */
export function eraser(options = {}) {
  const w = 78;
  const h = 78;
  const scene = (q) => {
    const p = rotZ(q, -34);
    const block = box(p, [0, 0, 0], [0.98, 0.42, 0.36], 0.1);
    const sleeve = box(p, [0.22, 0, 0], [0.62, 0.46, 0.4], 0.05);
    const stripe = box(p, [0.22, 0, 0.37], [0.62, 0.1, 0.05]);
    return nearest([block, "rubber"], [sleeve, "sleeve"], [stripe, "stripe"]);
  };
  const top = render({
    w,
    h,
    view: 3.1,
    at: [-0.36, -0.28],
    pitch: 16,
    yaw: -14,
    scene,
    light: [-0.5, 0.85, 0.4],
    ambient: 0,
    ramps: { rubber: ["k", "s", "s", "c"], sleeve: ["k", "g", "g", "g"], stripe: ["y"] },
    ...options,
  });
  // Under it, the rows of a timeline, wiped clean where the eraser has been.
  const wiped = (x, y) => {
    const [ax, ay, bx, by] = [82, 22, 30, 57];
    const t = clamp(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2));
    return Math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)) < 12.5;
  };
  const bars = [
    [[5, 24, "k"], [27, 40, "g"], [43, 73, "k"]],
    [[5, 13, "g"], [16, 52, "k"], [55, 73, "g"]],
    [[5, 33, "k"], [36, 62, "g"], [65, 73, "k"]],
    [[5, 20, "g"], [23, 36, "k"], [39, 73, "k"]],
    [[5, 41, "k"], [44, 58, "g"], [61, 73, "k"]],
    [[5, 11, "k"], [14, 30, "g"], [33, 73, "k"]],
    [[5, 28, "g"], [31, 66, "k"], [69, 73, "g"]],
    [[5, 47, "k"], [50, 73, "g"]],
  ];
  const field = plot(w, h, (x, y) => {
    const row = Math.floor((y - 4) / 9);
    if (y < 4 || (y - 4) % 9 > 5 || !bars[row] || wiped(x, y)) return ".";
    return bars[row].find(([from, to]) => x >= from && x <= to)?.[2] ?? ".";
  });
  return stamp(field, top);
}

/** Hills, a pine and the sun: something to look at that is properly far away. */
export function faraway() {
  const w = 38;
  const h = 26;
  return plot(w, h, (x, y) => {
    const sun = Math.hypot(x - 26.5, y - 9.5) < 5.6;
    const far = 15 + Math.sin(x * 0.24 + 0.6) * 2.4 - Math.cos(x * 0.11) * 1.5;
    const near = 20.5 - Math.sin(x * 0.13 + 1.1) * 2.6;
    const px = Math.abs(x - 8);
    const tier = y >= 6 && y <= 18 ? ((y - 6) % 4) + 0.6 + Math.floor((y - 6) / 4) * 0.7 : -1;
    if (px <= tier || (px < 1 && y > 17 && y < 22)) return "k";
    if (y >= near) return "k";
    if (y >= far) return (x + y) % 2 ? "k" : "c";
    if (sun) return "y";
    if ((y === 4 && x > 13 && x < 19) || (y === 3 && x > 14 && x < 18) || (y === 7 && x > 32) || (y === 6 && x > 33 && x < 37)) return "c";
    return ".";
  });
}
