/**
 * The picture links show when they're shared, as an HTML page of 1200 by 630:
 *
 *   node art/social.mjs social.html
 *
 * Open it in a browser, take a screenshot of the page and save it as
 * app/opengraph-image.png.
 */
import { readFileSync, writeFileSync } from "node:fs";

const { rows: cat } = JSON.parse(readFileSync(new URL("../lib/dots/pictures/hero-cat.json", import.meta.url), "utf8"));
const INKS = { k: "#17211c", c: "#fff9ec", y: "#ffdc3d" };
const [W, H] = [1200, 630];
const PITCH = 8;
const COLS = W / PITCH;
const ROWS = Math.ceil(H / PITCH);
const [X, Y] = [22, ROWS - cat.length - 2];

let dots = "";
const dot = (x, y, r, fill) => (dots += `<circle cx="${((x + 0.5) * PITCH).toFixed(1)}" cy="${(H - (ROWS - y - 0.5) * PITCH).toFixed(1)}" r="${(r * PITCH).toFixed(2)}" fill="${fill}"/>`);

for (let y = 0; y < ROWS; y++) {
  const up = ROWS - 1 - y;
  const t = Math.min(1, Math.max(0, (45 - up) / 24));
  for (let x = 0; x < COLS; x++) {
    const ink = cat[y - Y]?.[x - X];
    if (ink && ink !== ".") dot(x, y, 0.43, INKS[ink]);
    else if (t > 0) dot(x, y, 0.045 + 0.335 * t * t * (3 - 2 * t), up < 3 ? "#119149" : "#25b35f");
  }
}

const ring = Array.from({ length: 20 }, (_, i) => `<circle cx="${(25 * Math.sin((i * Math.PI) / 10)).toFixed(2)}" cy="${(-25 * Math.cos((i * Math.PI) / 10)).toFixed(2)}" r="2.3" fill="#17211c"/>`).join("");

writeFileSync(
  process.argv[2],
  `<!doctype html><meta charset="utf-8">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Newsreader:opsz,wght@6..72,200..800&family=Mona+Sans&display=block">
<style>body{margin:0;width:${W}px;height:${H}px;background:#bbd4ff;overflow:hidden;position:relative}
h1{position:absolute;inset:40px 0 auto;margin:0;text-align:center;font:330 108px/1 Newsreader;letter-spacing:-.045em;color:#17211c}
svg{position:absolute;inset:0}
p{position:absolute;left:940px;top:248px;margin:0;padding:17px 24px 19px;border-radius:9px;background:#17211c;color:#fff9ec;font:330 42px/1 Newsreader;letter-spacing:-.03em}
span{display:block;margin-top:9px;font:400 21px/1.2 "Mona Sans";letter-spacing:-.018em;color:#fff9ecc0}</style>
<h1>Look up every 20&nbsp;minutes</h1>
<svg width="${W}" height="${H}">${dots}<g transform="translate(884 292) scale(1.25)"><circle r="31" fill="#bbd4ff"/>${ring}<circle r="13" fill="#ffdc3d"/></g></svg>
<p>Eyezen<span>For your menu bar</span></p>`,
);
