/** Writes an HTML sheet of dot pictures, to look at while drawing. */
import { writeFileSync } from "node:fs";

export const INKS = { k: "#17211C", c: "#FFF9EC", s: "#BBD4FF", g: "#25B35F", d: "#0F8A45", y: "#FFDC3D", p: "#DFE9FF" };

export function svg(rows, { pitch = 9, r = 0.41, inks = INKS } = {}) {
  const w = Math.max(...rows.map((l) => l.length));
  let out = "";
  rows.forEach((row, y) =>
    [...row].forEach((c, x) => {
      if (c !== "." && c !== "_") out += `<circle cx="${x + 0.5}" cy="${y + 0.5}" r="${r}" fill="${inks[c] ?? "red"}"/>`;
    }),
  );
  return `<svg width="${w * pitch}" height="${rows.length * pitch}" viewBox="0 0 ${w} ${rows.length}">${out}</svg>`;
}

export function proof(file, pictures) {
  writeFileSync(
    file,
    `<!doctype html><meta charset="utf-8"><style>body{margin:0;padding:20px;display:flex;flex-wrap:wrap;gap:16px;background:#ddd;font:12px system-ui}div{padding:20px}svg{display:block}</style>` +
      pictures.map(({ name, rows, bg = INKS.s, pitch }) => `<div style="background:${bg}">${name}${svg(rows, { pitch })}</div>`).join(""),
  );
}
