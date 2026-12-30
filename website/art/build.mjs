/**
 * Draws every dot picture and writes it to lib/dots/pictures/*.json.
 *
 *   node art/build.mjs
 *
 * A picture is `{ rows }`; one that moves also has `frames`, each a patch
 * `{ x, y, rows }` stamped over the still picture ("_" clears a dot).
 */
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { heroCat } from "./cat.mjs";
import { blankBadge, eraser, faraway, padlock, peekingCat, questionCat } from "./objects.mjs";

const out = new URL("../lib/dots/pictures/", import.meta.url);
mkdirSync(out, { recursive: true });

/** Drops empty rows and columns round the edge. */
function trim(rows, pad = 0) {
  const filled = (row) => /[^.]/.test(row);
  const top = Math.max(0, rows.findIndex(filled) - pad);
  const bottom = rows.length - Math.max(0, [...rows].reverse().findIndex(filled) - pad);
  const kept = rows.slice(top, bottom);
  const left = Math.max(0, Math.min(...kept.filter(filled).map((r) => r.search(/[^.]/))) - pad);
  const right = Math.max(...kept.map((r) => r.length - (r.match(/\.*$/)?.[0].length ?? 0))) + pad;
  return { rows: kept.map((r) => r.slice(left, right)), left, top };
}

/** The smallest patch that turns `from` into `to`. */
function patch(from, to) {
  let [x0, y0, x1, y1] = [Infinity, Infinity, -1, -1];
  from.forEach((row, y) =>
    [...row].forEach((c, x) => {
      if (c === to[y][x]) return;
      [x0, y0, x1, y1] = [Math.min(x0, x), Math.min(y0, y), Math.max(x1, x), Math.max(y1, y)];
    }),
  );
  if (x1 < 0) return { x: 0, y: 0, rows: [] };
  const rows = [];
  for (let y = y0; y <= y1; y++) rows.push([...to[y].slice(x0, x1 + 1)].map((c) => (c === "." ? "_" : c)).join(""));
  return { x: x0, y: y0, rows };
}

const save = (name, picture) => {
  writeFileSync(new URL(`${name}.json`, out), JSON.stringify(picture) + "\n");
  console.log(name.padEnd(12), `${picture.rows[0].length} x ${picture.rows.length}`);
};

// The hero: the cat at rest, its tail through one sway, and its eye closing.
const still = heroCat();
const box = trim(still);
const crop = (rows) => rows.slice(box.top, box.top + box.rows.length).map((r) => r.slice(box.left, box.left + box.rows[0].length));
save("hero-cat", {
  rows: box.rows,
  tail: [-1, -0.75, -0.5, -0.25, 0, 0.25, 0.5, 0.75, 1].map((tail) => patch(box.rows, crop(heroCat({ tail })))),
  // The lid comes down over the yellow, half way and then all the way.
  blink: [12, 99].map((lid) => patch(box.rows, box.rows.map((row, y) => (y < lid ? row.replaceAll("y", "k") : row)))),
});

save("peeking-cat", { rows: trim(peekingCat()).rows });
save("question-cat", { rows: trim(questionCat()).rows });
save("padlock", { rows: trim(padlock()).rows });
save("badge", { rows: trim(blankBadge()).rows });
save("eraser", { rows: trim(eraser()).rows });
save("faraway", { rows: faraway() });

// The name, traced from Newsreader once and kept as text.
save("wordmark", { rows: readFileSync(new URL("./wordmark.txt", import.meta.url), "utf8").trimEnd().split("\n") });
