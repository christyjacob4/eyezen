import { dotPaths, dotText } from "@/lib/dots/rows";
import { cn } from "@/lib/utils";

/**
 * The app's charts, all of them dots: full ones for what's there, small ones
 * for what isn't. Drawn as SVG whose unit is one dot's cell.
 */

/** `count` dots from column `from`, as the kind of dashed line DotPicture uses. For use inside an <svg>. */
export function DotRow({ from, count, y = 0, size, color }: { from: number; count: number; y?: number; size: number; color: string }) {
  if (count <= 0) return null;
  return (
    <path
      d={`M${from + 0.5} ${y + 0.5}h${count - 1}.01`}
      stroke={color}
      strokeWidth={size}
      strokeLinecap="round"
      strokeDasharray="0 1"
      fill="none"
    />
  );
}

/** A share of something as a row of dots. */
export function DotBar({
  fraction,
  count = 30,
  color = "var(--ink)",
  unlit = "color-mix(in srgb, currentColor 20%, transparent)",
  delay = 0,
  className,
}: {
  fraction: number;
  count?: number;
  color?: string;
  unlit?: string;
  delay?: number;
  className?: string;
}) {
  const filled = Math.max(1, Math.round(Math.min(1, fraction) * count));
  return (
    <svg viewBox={`0 0 ${count} 1`} aria-hidden className={cn("block w-full", className)}>
      <DotRow from={filled} count={count - filled} size={0.32} color={unlit} />
      <g className="m-draw" style={{ "--d": `${delay}ms`, "--draw": "900ms" } as React.CSSProperties}>
        <DotRow from={0} count={filled} size={0.78} color={color} />
      </g>
    </svg>
  );
}

/** The time on a small dot display: lit digits on a field of faint dots. */
export function DotClock({ text, columns = 39, className }: { text: string; columns?: number; className?: string }) {
  const digits = dotText(text, "k");
  const left = Math.floor((columns - digits[0].length) / 2);
  return (
    <svg viewBox={`0 0 ${columns} 9`} aria-hidden className={cn("block w-full", className)}>
      {Array.from({ length: 9 }, (_, y) => (
        <DotRow key={y} from={0} count={columns} y={y} size={0.34} color="rgb(23 33 28 / 0.14)" />
      ))}
      {dotPaths(digits, left, 1).map(([ink, d]) => (
        <path key={ink} d={d} stroke="var(--ink)" strokeWidth={0.88} strokeLinecap="round" strokeDasharray="0 1" />
      ))}
    </svg>
  );
}

/** A dot for each minute left. Time runs out from the left, and the dot it's on shrinks as it goes. */
export function DotCountdown({ left, count = 20, className }: { left: number; count?: number; className?: string }) {
  return (
    <svg viewBox={`0 0 ${count} 1`} aria-hidden className={cn("block w-full", className)}>
      {Array.from({ length: count }, (_, i) => {
        const share = Math.min(1, Math.max(0, left * count - (count - 1 - i)));
        const lit = share > 0.02;
        return (
          <circle
            key={i}
            cx={i + 0.5}
            cy={0.5}
            r={Number((0.32 * (0.38 + 0.62 * (lit ? share : 0))).toFixed(3))}
            fill={lit ? "var(--ink)" : "rgb(23 33 28 / 0.3)"}
          />
        );
      })}
    </svg>
  );
}

/** Columns of dots, a dot for each step up, with some columns emphasised. */
export function DotColumns({ values, strong, delay = 0 }: { values: number[]; strong: (value: number, index: number) => boolean; delay?: number }) {
  const step = 13;
  const pitch = 8.5;
  const top = Math.max(1, ...values);
  return (
    <svg width={values.length * step} height={34} viewBox={`0 0 ${values.length * step} 34`} aria-hidden className="block max-w-full">
      {values.map((value, i) => {
        const filled = value > 0 ? Math.max(1, Math.round((value / top) * 4)) : 0;
        return (
          <g key={i} className="m-fade" style={{ "--d": `${delay + 150 + i * 40}ms` } as React.CSSProperties}>
            {Array.from({ length: Math.max(1, filled) }, (_, row) => (
              <circle
                key={row}
                cx={(i + 0.5) * step}
                cy={34 - (row + 0.5) * pitch}
                r={(pitch * (filled ? 0.84 : 0.3)) / 2}
                fill="var(--ink)"
                fillOpacity={filled ? (strong(value, i) ? 1 : 0.34) : 0.35}
              />
            ))}
          </g>
        );
      })}
    </svg>
  );
}

/** A strip of grass along the bottom of a shared picture. */
export function Grass({ color, ground, className }: { color: string; ground: string; className?: string }) {
  const columns = 92;
  return (
    <svg viewBox={`0 0 ${columns} 7`} aria-hidden className={cn("block w-full", className)}>
      {Array.from({ length: 7 }, (_, up) => {
        const grown = Math.min(1, 1 - (up - 3) / 4);
        const size = 0.09 + 0.67 * grown * grown * (3 - 2 * grown);
        return <DotRow key={up} from={0} count={columns} y={6 - up} size={Number(size.toFixed(3))} color={up < 3 ? ground : color} />;
      })}
    </svg>
  );
}

/** The system's own pause symbol, two solid bars. */
export function PauseBars({ size = 11 }: { size?: number }) {
  return (
    <svg viewBox="0 0 10 12" height={size} aria-hidden className="shrink-0" fill="currentColor">
      <rect width="3.4" height="12" rx="1" />
      <rect x="6.6" width="3.4" height="12" rx="1" />
    </svg>
  );
}
