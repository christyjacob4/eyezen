/**
 * Eyezen's mark: lines, like text on a screen, that loosen into dots. It fits a
 * 100 by 100 box. Use fewer rows the smaller it's shown: 11 for an app icon, 7
 * from about 28 px, 5 below that. `Config/make_icon.swift` draws the same shape.
 */
export function mark(rows: 5 | 7 | 11) {
  const R = 50;
  const pitch = (R * 2) / rows;
  const r = pitch * (rows === 5 ? 0.36 : 0.34);
  const n = (x: number) => Number(x.toFixed(2));
  const lines: [from: number, to: number, y: number][] = [];
  const dots: [x: number, y: number, r: number][] = [];
  for (let j = 0; j < rows; j++) {
    const y = (j + 0.5) * pitch;
    const half = Math.sqrt(R * R - (y - R) ** 2);
    // Where this line lets go of its end.
    const go = R - R * 0.12 + Math.sin(j * 1.9) * R * 0.1;
    const from = R - half + r;
    const to = Math.min(go, R + half - r);
    if (to > from) lines.push([n(from), n(to), n(y)]);
    for (let x = to > from ? to + pitch : from; x < R + half - r * 0.3; x += pitch) {
      dots.push([n(x), n(y), n(r * (1.18 - 0.86 * Math.min(1, Math.max(0, (x - go) / (R * 1.15)))))]);
    }
  }
  return { lines, dots, stroke: n(r * 2) };
}
