/**
 * The picture links show when they're shared, as an HTML page of 1200 by 630:
 *
 *   node art/social.mjs social.html
 *
 * Open it in a browser, take a screenshot of the page and save it as
 * app/opengraph-image.png. It's the sea from the top of the homepage.
 */
import { writeFileSync } from "node:fs";
import { mark } from "../lib/mark.ts";

const [W, H, PITCH] = [1200, 630, 7.5];
const [COLS, ROWS] = [W / PITCH, H / PITCH];
const [HORIZON, SUN_X, SUN_R] = [54, 128, 16];
const SUN_Y = HORIZON - SUN_R * 0.45;
const TIME = 5.2;

const hash = (a, b) => {
  const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453;
  return s - Math.floor(s);
};
const clamp = (x) => Math.min(1, Math.max(0, x));

let dots = "";
const dot = (x, y, size, fill) => {
  if (size > 0.05) dots += `<circle cx="${((x + 0.5) * PITCH).toFixed(1)}" cy="${((y + 0.5) * PITCH).toFixed(1)}" r="${((size * PITCH) / 2).toFixed(2)}" fill="${fill}"/>`;
};

for (let y = 0; y < HORIZON; y++) {
  for (let x = 0; x < COLS; x++) {
    const away = Math.hypot(x - SUN_X, y - SUN_Y) / SUN_R;
    if (away < 1) dot(x, y, 0.94, "#ffdc3d");
    else if (away < 2.7) dot(x, y, 0.36 * (1 - (away - 1) / 1.7) ** 1.6, "#ffdc3d");
    if (away > 1.1 && hash(x * 1.7, y * 3.1) > 0.9935 && x > COLS * 0.55) dot(x, y, 0.4, "#fff9ec");
  }
}
for (let j = 0; j < ROWS - HORIZON; j++) {
  const depth = j / (ROWS - HORIZON);
  for (let x = 0; x < COLS; x++) {
    const w =
      0.5 * Math.sin((x * 0.1) / (0.35 + depth) + TIME * 0.9 + j * 0.9) +
      0.35 * Math.sin((x * 0.037) / (0.35 + depth) - TIME * 0.55 + j * 1.7) +
      0.15 * Math.sin(x * 0.31 + TIME * 1.3 + j * 0.4);
    const size = (0.24 + 0.56 * depth) * (0.66 + 0.42 * w);
    const path = Math.abs(x - SUN_X - Math.sin(j * 1.3 + TIME * 0.8) * (1 + depth * 3)) / (SUN_R * (0.5 + depth * 0.75));
    const lit = path < 1 && w > -0.25 + path * 0.7;
    const quiet = 0.35 + 0.65 * Math.max(clamp((x / COLS - 0.4) / 0.2), clamp((depth - 0.3) / 0.3));
    dot(x, HORIZON + j + w * (0.1 + 0.4 * depth), lit ? Math.min(0.94, size * 1.3 + 0.12) : size * quiet, lit ? "#ffdc3d" : w > 0.62 ? "#9fc0fb" : depth < 0.3 ? "#41639c" : "#5480c8");
  }
}

const { lines, dots: loose, stroke } = mark(7);
const logo =
  lines.map(([from, to, y]) => `<path d="M${from} ${y}H${to}" stroke="#fff9ec" stroke-width="${stroke}" stroke-linecap="round"/>`).join("") +
  loose.map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff9ec"/>`).join("");

writeFileSync(
  process.argv[2],
  `<!doctype html><meta charset="utf-8">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Newsreader:opsz,wght@6..72,200..800&display=block">
<style>body{margin:0;width:${W}px;height:${H}px;background:#17211c;color:#fff9ec;overflow:hidden;position:relative;font-family:Newsreader}
.sea{position:absolute;inset:0}
p{position:absolute;left:64px;top:52px;margin:0;display:flex;align-items:center;gap:16px;font-size:44px;line-height:1;font-weight:350;letter-spacing:-.03em}
h1{position:absolute;left:60px;top:158px;margin:0;font:330 100px/.98 Newsreader;letter-spacing:-.045em}</style>
<svg class="sea" width="${W}" height="${H}">${dots}</svg>
<p><svg width="44" height="44" viewBox="0 0 100 100">${logo}</svg>Eyezen</p>
<h1>Give your eyes<br>somewhere to go</h1>`,
);
