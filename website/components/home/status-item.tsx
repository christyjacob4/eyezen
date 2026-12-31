import { cn } from "@/lib/utils";

/**
 * The app's menu bar item, drawn as `TimerMark.swift` draws it: five lines that
 * turn to dots as the break gets closer, and the time in dots, all on one grid.
 */
const PITCH = 2.5;
const DOT = 2;
const ACROSS = [4, 6, 6, 6, 4];
const ORDER = [2, 0, 4, 1, 3];
const DIGITS: Record<string, string[]> = {
  "0": ["111", "101", "101", "101", "111"],
  "1": ["010", "110", "010", "010", "111"],
  "2": ["111", "001", "111", "100", "111"],
  "3": ["111", "001", "011", "001", "111"],
  "4": ["101", "101", "111", "001", "001"],
  "5": ["111", "100", "111", "001", "111"],
  "6": ["111", "100", "111", "101", "111"],
  "7": ["111", "001", "001", "010", "010"],
  "8": ["111", "101", "111", "101", "111"],
  "9": ["111", "101", "111", "001", "111"],
  ":": ["0", "1", "0", "1", "0"],
};
const DIGITS_AT = PITCH * 5 + DOT + 5;

/** `solid` is the share of the time left, from 1 (all lines) to 0 (all dots). */
export function StatusItem({ solid, time, className }: { solid: number; time: string; className?: string }) {
  const dots: [x: number, y: number][] = [];
  const lines: [x: number, y: number, length: number][] = [];
  ACROSS.forEach((count, row) => {
    const left = ((6 - count) / 2) * PITCH;
    const gone = Math.min(1, Math.max(0, (1 - solid) * 1.6 - ORDER[row] * 0.15));
    const line = (count - 1) * PITCH * (1 - gone);
    if (gone < 0.98) lines.push([left, row, Number(line.toFixed(2))]);
    for (let i = 0; i < count; i++) if (gone >= 0.98 || i * PITCH >= line + DOT) dots.push([left + i * PITCH, row]);
  });
  let x = DIGITS_AT;
  for (const c of time) {
    DIGITS[c].forEach((bits, row) => [...bits].forEach((bit, i) => bit === "1" && dots.push([x + i * PITCH, row])));
    x += (DIGITS[c][0].length + 1) * PITCH;
  }
  const width = x - PITCH - (PITCH - DOT);
  return (
    <svg width={width} height={12} viewBox={`0 0 ${width} 12`} aria-hidden className={cn("block shrink-0", className)}>
      {lines.map(([left, row, length]) => (
        <rect key={row} x={left} y={row * PITCH} width={length + DOT} height={DOT} rx={1} fill="currentColor" />
      ))}
      {dots.map(([left, row]) => (
        <circle key={`${left} ${row}`} cx={left + 1} cy={row * PITCH + 1} r={1} fill="currentColor" />
      ))}
    </svg>
  );
}
