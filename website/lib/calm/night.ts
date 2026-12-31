import { clamp, ease, type Field, INK } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

const GRID = "#46564d";
/** How wide the edge of the dark is, where the dots shrink. */
const SOFT = 0.55;

/** Even slower in and out than `ease`. */
const settle = (x: number) => {
  const t = clamp(x);
  return t * t * t * (t * (t * 6 - 15) + 10);
};

/** Small steady stars, as shares of the width and height. They keep clear of the words and of the row of dots that tells the time. */
const STARS: [x: number, y: number, size: number][] = [
  [0.09, 0.2, 0.34],
  [0.19, 0.09, 0.26],
  [0.31, 0.24, 0.3],
  [0.43, 0.1, 0.26],
  [0.6, 0.16, 0.3],
  [0.9, 0.12, 0.26],
  [0.93, 0.5, 0.34],
  [0.08, 0.55, 0.28],
  [0.2, 0.72, 0.26],
  [0.82, 0.7, 0.3],
];

export const night: BreakIdea = {
  id: "night",
  name: "Lights out",
  idea: "The screen goes dark from the edges in, until there's a thin moon and a few stars. Almost nothing to look at.",
  ground: "#17211c",
  text: "#fff9ec",
  words: "middle",
  loop: "night",
  tone: "tone-night",
  draw(f: Field, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim < 0.02) return;
    const t = m.t;
    // The grid goes dark by the thirteenth second, evenly, and half of it comes back over the last five.
    const dusk = ease((t - 2) / 11);
    const left = m.done > 0 ? m.t / m.done - m.t : Infinity;
    const dawn = settle((5 - left) / 5);
    const reach = 1.6 * Math.sqrt(1 - dusk);

    // Things that own a cell, so the grid leaves it alone.
    const taken = new Set<number>();
    const place = (x: number, y: number, size: number, color: string) => {
      if (size * dim < 0.05 || x < 0 || y < 0 || x >= columns || y >= rows) return;
      taken.add(y * columns + x);
      dot(x, y, size * dim, color);
    };

    // The moon, a thin crescent: a disc less a slightly smaller one, edges drawn by size alone.
    const moon = settle((t - 7) / 5) * (1 - dawn);
    if (moon > 0.02) {
      const radius = Math.min(rows * 0.075, columns * 0.06);
      const [mx, my] = [columns * 0.76, rows * 0.25];
      const [bx, by, br] = [mx + radius * 0.58, my - radius * 0.25, radius * 0.92];
      for (let y = Math.floor(my - radius - 1); y <= my + radius + 1; y++)
        for (let x = Math.floor(mx - radius - 1); x <= mx + radius + 1; x++) {
          const d = Math.max(Math.hypot(x + 0.5 - mx, y + 0.5 - my) - radius, br - Math.hypot(x + 0.5 - bx, y + 0.5 - by));
          place(x, y, clamp(0.5 - d) * 0.72 * moon, INK.cream);
        }
    }

    // Stars come in as the dark reaches them, and go as the light comes back.
    for (const [i, [sx, sy, size]] of STARS.entries()) {
      const x = Math.round(sx * columns);
      const y = Math.round(sy * rows);
      const nx = ((x + 0.5) / columns) * 2 - 1;
      const ny = ((y + 0.5) / rows) * 2 - 1;
      const dark = 1 - clamp((reach - Math.hypot(nx, ny) / Math.SQRT2) / SOFT);
      place(x, y, size * clamp((dark - 0.6) / 0.4) * settle((t - 6 - i * 0.4) / 2.5) * (1 - dawn), INK.cream);
    }

    // The grid: dark from the edges in, then back from the bottom up. Quieter behind the words.
    for (let y = 0; y < rows; y++) {
      const ny = ((y + 0.5) / rows) * 2 - 1;
      const bottom = 1 - (y + 0.5) / rows;
      const lift = clamp(Math.abs(ny + 0.03) - 0.16, 0, 0.2) / 0.2;
      for (let x = 0; x < columns; x++) {
        const nx = ((x + 0.5) / columns) * 2 - 1;
        const edge = Math.hypot(nx, ny) / Math.SQRT2;
        const lit = Math.max(ease((reach - edge) / SOFT), 0.55 * ease((dawn * 1.9 - bottom) / 0.9));
        if (lit < 0.01) continue;
        const hush = 0.25 + 0.75 * ease(Math.max(lift, clamp((Math.abs(nx) - 0.3) / 0.2)));
        const size = 0.5 * lit * hush * dim;
        if (size < 0.05 || taken.has(y * columns + x)) continue;
        dot(x, y, size, GRID);
      }
    }
  },
};
