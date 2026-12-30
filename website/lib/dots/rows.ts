/**
 * A dot picture as rows of characters, one per dot. "." is no dot; a letter is
 * one of the site's inks (--dot-k, --dot-c, ... in app/globals.css).
 */
export type Rows = readonly string[];

/** Part of a picture, stamped over it at a column and row. "_" clears a dot. */
export type Patch = { x: number; y: number; rows: Rows };

/**
 * One path per ink. Each run of dots is a horizontal line, which a dash of
 * `0 1` with round caps turns back into dots (see DotPicture).
 */
export function dotPaths(rows: Rows, x0 = 0, y0 = 0): [ink: string, d: string][] {
  const paths = new Map<string, string>();
  rows.forEach((row, y) => {
    let x = 0;
    while (x < row.length) {
      const ink = row[x];
      let end = x + 1;
      while (row[end] === ink) end++;
      if (ink !== "." && ink !== "_") {
        // The hundredth keeps the last dot of the run.
        paths.set(ink, `${paths.get(ink) ?? ""}M${x0 + x + 0.5} ${y0 + y + 0.5}h${end - x - 1}.01`);
      }
      x = end;
    }
  });
  return [...paths];
}

export function stamp(rows: Rows, { x, y, rows: top }: Patch): string[] {
  return rows.map((row, i) => {
    const over = top[i - y];
    if (!over) return row;
    let out = row.slice(0, x);
    for (let j = 0; j < over.length; j++) out += over[j] === "." ? row[x + j] : over[j] === "_" ? "." : over[j];
    return out + row.slice(x + over.length);
  });
}

/** A picture from a function of the dot's column and row. */
export function plot(width: number, height: number, ink: (x: number, y: number) => string | undefined): string[] {
  return Array.from({ length: height }, (_, y) => Array.from({ length: width }, (_, x) => ink(x, y) ?? ".").join(""));
}

/** Dot digits, five by seven. */
const digits: Record<string, string[]> = {
  "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
  "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
  "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
  "3": ["01110", "10001", "00001", "00110", "00001", "10001", "01110"],
  "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
  "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
  "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
  "7": ["11111", "00001", "00010", "00100", "00100", "01000", "01000"],
  "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
  "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
  ":": ["0", "0", "1", "0", "1", "0", "0"],
};

/** "20:00" in dots of one ink, a dot apart. */
export function dotText(text: string, ink: string): string[] {
  return Array.from({ length: 7 }, (_, y) =>
    [...text].map((c) => digits[c][y].replaceAll("1", ink).replaceAll("0", ".")).join("."),
  );
}
