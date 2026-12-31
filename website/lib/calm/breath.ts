import { clamp, ease, type Field, INK } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

const SWELL = 4;
const BREATH = 10;
const DIM = "#6f7a70";

const mix = (a: string, b: string, t: number) => {
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const k = Math.round(clamp(t) * 12) / 12;
  const part = (shift: number) => Math.round(((m >> shift) & 255) + (((n >> shift) & 255) - ((m >> shift) & 255)) * k);
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

/** 0 to 1 and back: four seconds up, six down, with rounded turns and no overshoot. */
const swell = (t: number) => {
  const q = t % BREATH;
  return q < SWELL ? 0.5 - 0.5 * Math.cos((Math.PI * q) / SWELL) : 0.5 + 0.5 * Math.cos((Math.PI * (q - SWELL)) / (BREATH - SWELL));
};

export const breath: BreakIdea = {
  id: "breath",
  name: "Two breaths",
  idea: "A soft ring of light, shaped a little like an eye, swells and settles. Breathe with it.",
  ground: "#17211c",
  text: "#fff9ec",
  words: "middle",
  loop: "breath",
  tone: "tone-warm",
  draw(f: Field, m) {
    const { columns, rows, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0) return;
    // It goes on breathing every ten seconds, however long the break is.
    const e = swell(m.t);
    const ry = Math.min(rows * 0.47, columns * 0.4) * (0.9 + 0.13 * e);
    const rx = Math.min(ry * 1.45, columns * 0.48);
    const [cx, cy] = [columns / 2, rows / 2];
    const gap = 2;
    for (let k = 0, y = 0; y < rows + 1; k++, y = k * gap * 0.866) {
      for (let x = (k % 2) * (gap / 2); x < columns + 1; x += gap) {
        const p = Math.hypot((x - cx) / rx, (y - cy) / ry);
        if (p >= 1) continue;
        // A quiet middle, a bright ring about two thirds out, fading to nothing at the rim.
        const body = p < 0.62 ? 0.12 + 0.88 * ease(p / 0.62) : (1 - ease((p - 0.62) / 0.38)) ** 1.15;
        // Nothing behind the words.
        const hush = 1 - ease((1 - Math.hypot((x - cx) / (columns * 0.42), (y - cy) / (rows * 0.19))) / 0.6);
        const light = body * hush * (0.7 + 0.3 * e);
        dot(x, y, 1.02 * light * dim, mix(DIM, INK.sky, light));
      }
    }
  },
};
