import { clamp, ease, INK } from "@/lib/dots/field";
import type { BreakIdea } from "./scene";

/** A flat shade between two inks, in a few steps so the canvas keeps a short list of colours. */
const STEPS = 8;
const mix = (a: string, b: string, t: number) => {
  const k = Math.round(clamp(t) * STEPS) / STEPS;
  const [m, n] = [parseInt(a.slice(1), 16), parseInt(b.slice(1), 16)];
  const part = (shift: number) => Math.round(((m >> shift) & 255) + ((((n >> shift) & 255) - ((m >> shift) & 255)) * k));
  return `#${((1 << 24) | (part(16) << 16) | (part(8) << 8) | part(0)).toString(16).slice(1)}`;
};

const WATER = "#38557d";
const HAZE = mix(INK.ink, INK.sun, 0.5);

export const sunset: BreakIdea = {
  id: "sunset",
  name: "Last light",
  idea: "The sun goes down over a quiet sea. When it's gone, the break is over.",
  ground: "#17211c",
  text: "#fff9ec",
  words: "upper",
  loop: "sunset",
  tone: "tone-warm",
  draw(f, m) {
    const { columns, rows, time, dot } = f;
    const dim = m.arrive * (1 - m.leave);
    if (dim <= 0.01) return;

    const horizon = Math.floor(rows * 0.68);
    const radius = Math.min(rows * 0.125, columns * 0.09);
    const sunX = columns * 0.5;
    // Level with the horizon when the sun is gone: a little above it at the start, an even sink.
    const sunY = horizon - radius * 1 + m.done * radius * 2;
    // The light on the water goes first, the sun's last sliver after.
    const light = 1 - ease((m.done - 0.6) / 0.4);
    const deep = rows - horizon;

    // The sun, and a few small dots around it for a soft edge.
    const reach = radius * 2.7;
    for (let y = Math.max(0, Math.floor(sunY - reach)); y < horizon; y++)
      for (let x = Math.max(0, Math.floor(sunX - reach)); x <= Math.min(columns - 1, sunX + reach); x++) {
        const away = Math.hypot(x - sunX, y - sunY);
        const inside = clamp(radius - away + 0.5);
        if (inside > 0) {
          dot(x, y, 0.82 * inside * dim, INK.sun);
          continue;
        }
        const glow = 1 - (away / radius - 1) / 1.7;
        if (glow > 0) dot(x, y, 0.42 * glow * glow * light * dim, HAZE);
      }

    // The sea: rows of small dots, a little bigger as they come nearer.
    const narrow = 1 - 0.75 * ease(m.done);
    for (let j = 0; j < deep; j++) {
      const d = j / deep;
      const y = horizon + j;
      const half = radius * (0.7 + 2.6 * d) * narrow;
      const fade = 1 - 0.3 * d;
      for (let x = 0; x < columns; x++) {
        // A very slow swell, a size change and nothing more.
        const swell = 0.5 + 0.5 * Math.sin(x * 0.07 + j * 0.8 + time * 0.3);
        const base = (0.2 + 0.36 * d) * (0.85 + 0.15 * swell);
        const toward = Math.abs(x - sunX) / half;
        const on = toward < 1 ? ease(1 - toward) * light * fade : 0;
        if (on > 0.02) {
          const size = Math.max(base, (0.35 + 0.45 * swell) * on * (0.7 + 0.5 * d));
          dot(x, y, size * dim, mix(WATER, INK.sun, on * 0.85));
        } else dot(x, y, base * dim, WATER);
      }
    }
  },
};
