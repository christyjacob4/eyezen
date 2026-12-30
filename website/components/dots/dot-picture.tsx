import { dotPaths, type Rows } from "@/lib/dots/rows";
import { cn } from "@/lib/utils";

/** The dots of a picture as paths, for use inside an <svg> whose unit is one dot. */
export function Dots({ rows, x = 0, y = 0, size = 0.86 }: { rows: Rows; x?: number; y?: number; size?: number }) {
  return dotPaths(rows, x, y).map(([ink, d]) => (
    <path key={ink} d={d} stroke={`var(--dot-${ink})`} strokeWidth={size} strokeLinecap="round" strokeDasharray="0 1" fill="none" />
  ));
}

/** A dot picture. Decorative unless it has a `label`. */
export function DotPicture({
  rows,
  size,
  label,
  className,
  children,
}: {
  rows: Rows;
  /** A dot's width, where 1 touches its neighbours. */
  size?: number;
  label?: string;
  className?: string;
  children?: React.ReactNode;
}) {
  return (
    <svg
      viewBox={`0 0 ${rows[0].length} ${rows.length}`}
      className={cn("block h-auto w-full overflow-visible", className)}
      {...(label ? { role: "img", "aria-label": label } : { "aria-hidden": true })}
    >
      <Dots rows={rows} size={size} />
      {children}
    </svg>
  );
}

/**
 * Halftone that grows towards one side of its box: rows of dots, each row a
 * little larger than the last. `fade` is how many rows it takes to grow.
 */
export function Halftone({
  cols,
  rows,
  fade,
  ink,
  max = 0.8,
  className,
}: {
  cols: number;
  rows: number;
  fade: number;
  ink: string;
  max?: number;
  className?: string;
}) {
  return (
    <svg viewBox={`0 0 ${cols} ${rows}`} aria-hidden className={cn("block", className)} preserveAspectRatio="xMidYMax slice">
      {Array.from({ length: rows }, (_, y) => {
        const t = Math.min(1, (y + 1) / fade);
        return (
          <path
            key={y}
            d={`M.5 ${y + 0.5}h${cols - 1}.01`}
            stroke={`var(--dot-${ink})`}
            strokeWidth={Number((max * (0.12 + 0.88 * t * t * (3 - 2 * t))).toFixed(3))}
            strokeLinecap="round"
            strokeDasharray="0 1"
          />
        );
      })}
    </svg>
  );
}
