import { add, blend, box, ellipsoid, limb, render, rope, rotY, rotZ, sphere, union } from "./dots.mjs";

export const nearest = (...hits) => hits.reduce((a, b) => (b[0] < a[0] ? b : a));

/** An ear: a flattened cone, set wide on the skull and leaning out. */
const ear = (p, side) => {
  const root = [0.5, 2.44, side * 0.29];
  const q = [p[0], p[1], root[2] + (p[2] - root[2]) * 1.35];
  const tip = [0.36, 3.02, side * 0.44];
  return limb(q, root, tip, 0.29, 0.015);
};

/**
 * A cat sitting on an open laptop with its back to the screen, looking up and
 * away. `tail` swings the tip from -1 to 1.
 */
export function sittingCat({ tail = 0 } = {}) {
  const neck = [0.42, 1.86, 0];
  return (p) => {
    // Everything from the neck up turns together: up towards the far dot, and a little towards us.
    const big = 1.12;
    const near = [neck[0] + (p[0] - neck[0]) / big, neck[1] + (p[1] - neck[1]) / big, p[2] / big];
    let h = rotZ(near, -10, neck);
    h = rotY(h, 30, neck);
    const m = [h[0], h[1], Math.abs(h[2])];
    const skull = ellipsoid(h, [0.56, 2.24, 0], [0.5, 0.44, 0.52]);
    const cheeks = ellipsoid(m, [0.74, 2.1, 0.2], [0.3, 0.24, 0.28]);
    const muzzle = ellipsoid(m, [1.02, 2.07, 0.05], [0.15, 0.12, 0.15]);
    const ears = union(ear(h, 1), ear(h, -1));
    const head = blend(0.05, blend(0.1, skull, cheeks, muzzle), ears);
    const eye = ellipsoid(h, [0.96, 2.31, 0.24], [0.13, 0.15, 0.14]);
    const pupil = ellipsoid(h, [1.06, 2.33, 0.2], [0.06, 0.1, 0.07]);
    const nose = sphere(h, [1.17, 2.12, 0], 0.055);

    const s = [p[0], p[1], Math.abs(p[2])];
    const trunk = limb(p, [-0.38, 0.7, 0], [0.22, 1.42, 0], 0.62, 0.42);
    const ruff = limb(p, [0.24, 1.4, 0], neck, 0.42, 0.36);
    const chest = ellipsoid(p, [0.4, 1.2, 0], [0.3, 0.46, 0.34]);
    const thigh = ellipsoid(s, [-0.32, 0.52, 0.36], [0.6, 0.52, 0.28]);
    const foot = ellipsoid(s, [0.12, 0.11, 0.46], [0.4, 0.11, 0.15]);
    const leg = limb(s, [0.44, 1.0, 0.17], [0.6, 0.14, 0.18], 0.19, 0.12);
    const paw = ellipsoid(s, [0.74, 0.1, 0.18], [0.22, 0.1, 0.14]);
    const body = blend(0.16, trunk, ruff, chest, thigh, foot, leg, paw);

    // The tail lies along the deck, then lifts into a hook that sways.
    const sway = (k) => k * tail;
    const tailPts = [
      [-0.8, 0.26, 0.1, 0.17],
      [-1.2, 0.17, 0.3, 0.15],
      [-1.58 + sway(0.03), 0.24, 0.45, 0.14],
      [-1.82 + sway(0.1), 0.5, 0.5, 0.135],
      [-1.88 + sway(0.2), 0.86, 0.5, 0.13],
      [-1.78 + sway(0.32), 1.2, 0.5, 0.13],
      [-1.86 + sway(0.44), 1.5, 0.5, 0.125],
      [-2.1 + sway(0.5), 1.68 + sway(0.05), 0.5, 0.115],
    ];
    const fur = union(blend(0.1, body, rope(p, tailPts)), head);
    // A tuxedo cat: a white bib, white socks and a white chin.
    const bib = ellipsoid(p, [0.66, 1.26, 0], [0.26, 0.52, 0.3]) < 0;
    const sock = p[1] < 0.24 && (p[0] > 0.45 || (p[0] > 0.12 && p[2] > 0.25));
    const chin = ellipsoid(m, [1.06, 2.03, 0.06], [0.24, 0.15, 0.24]) < 0;
    return nearest([fur, bib || sock || chin ? "white" : "fur"], [eye, "eye"], [pupil, "nose"], [nose, "nose"]);
  };
}

/** The laptop under the cat: the deck, and the screen leaning back on its left. */
export function laptop(p, { lean = 24 } = {}) {
  const deck = box(p, [0.05, -0.1, 0], [2.35, 0.1, 1.2], 0.05);
  const hinge = [-2.25, -0.06, 0];
  const q = rotZ(p, -lean, hinge);
  const lid = box(q, add(hinge, [-0.05, 1.22, 0]), [0.06, 1.24, 1.2], 0.05);
  return nearest([deck, "deck"], [lid, "case"]);
}

export function heroCat(pose = {}, options = {}) {
  const cat = sittingCat(pose);
  return render({
    w: 92,
    h: 52,
    view: 7.2,
    at: [-0.55, 1.6],
    pitch: 3,
    light: [-0.55, 0.95, 0.3],
    ambient: 0,
    scene: (p) => nearest(cat(p), laptop(p)),
    ramps: {
      fur: ["k", "k", "k", "c"],
      eye: ["y"],
      nose: ["k"],
      white: ["c"],
      case: ["k", "k", "c"],
      deck: ["k", "k", "k", "c"],
    },
    ...options,
  });
}
