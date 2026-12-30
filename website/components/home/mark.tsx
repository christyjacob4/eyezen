import { mark } from "@/lib/mark";
import { cn } from "@/lib/utils";

/** The Eyezen mark in the text's own colour: lines, like text on a screen, that loosen into dots. */
export function Mark({ rows = 7, className }: { rows?: 5 | 7 | 11; className?: string }) {
  const { lines, dots, stroke } = mark(rows);
  return (
    <svg viewBox="0 0 100 100" aria-hidden className={cn("size-8 shrink-0", className)}>
      {lines.map(([from, to, y]) => (
        <path key={y} d={`M${from} ${y}H${to}`} stroke="currentColor" strokeWidth={stroke} strokeLinecap="round" />
      ))}
      {dots.map(([x, y, r]) => (
        <circle key={`${x} ${y}`} cx={x} cy={y} r={r} fill="currentColor" />
      ))}
    </svg>
  );
}

/** The app icon: the mark in cream on an ink tile. */
export function IconTile({ rows = 7, className }: { rows?: 5 | 7 | 11; className?: string }) {
  return (
    <span className={cn("grid size-11 shrink-0 place-items-center rounded-[22.6%] bg-ink text-cream", className)}>
      <Mark rows={rows} className="size-[74%]" />
    </span>
  );
}

export function Wordmark({ className }: { className?: string }) {
  return (
    <span className={cn("inline-flex items-center gap-3", className)}>
      <Mark className="size-[29px]" />
      <span className="display translate-y-[0.07em] text-[31px] leading-none tracking-[-0.03em]">Eyezen</span>
    </span>
  );
}
