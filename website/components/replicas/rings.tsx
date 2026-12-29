import { cn } from "@/lib/utils";

/** The app's ring colours, for the arcs and for text that has to stay readable. */
export const ringColors = { focus: "#22C55E", rest: "#3B82F6", eyes: "#F59E0B" } as const;
export const ringText = {
  focus: "text-[#15803D] dark:text-[#4ADE80]",
  rest: "text-[#1D4ED8] dark:text-[#60A5FA]",
  eyes: "text-[#B45309] dark:text-[#FBBF24]",
} as const;

export type RingValues = { focus: number; rest: number; eyes: number };

const allClosed = (rings: RingValues) => rings.focus >= 1 && rings.rest >= 1 && rings.eyes >= 1;

/**
 * The day's three rings around a pupil: Focus outside, Rest in the middle,
 * Eyes inside. The pupil lights up once all three close. Same geometry as the
 * app; size it with a class.
 */
export function Rings({
  rings,
  size,
  stroke,
  delay = 0,
  className,
}: {
  /** How far along each ring is; 1 is closed. */
  rings: RingValues;
  /** The drawing's own size, which `stroke` is measured in. */
  size: number;
  stroke: number;
  /** Delay before the rings fill once the surrounding <Reveal> plays, in ms. */
  delay?: number;
  className?: string;
}) {
  const spacing = stroke * 1.2;
  const outer = size / 2 - stroke / 2 - Math.max(0.5, size * 0.025);
  const pupil = Math.max(0.8, (outer - 2 * spacing - stroke / 2) * 0.56);
  const closed = allClosed(rings);
  const middle = size / 2;

  return (
    <svg viewBox={`0 0 ${size} ${size}`} className={cn("shrink-0", className)} aria-hidden>
      {(["focus", "rest", "eyes"] as const).map((name, i) => {
        const r = outer - i * spacing;
        const length = 2 * Math.PI * r;
        const value = Math.min(1, Math.max(0, rings[name]));
        return (
          <g key={name} transform={`rotate(-90 ${middle} ${middle})`} fill="none" stroke={ringColors[name]} strokeWidth={stroke}>
            <circle cx={middle} cy={middle} r={r} strokeOpacity={0.16} />
            {value > 0 && (
              <circle
                cx={middle}
                cy={middle}
                r={r}
                strokeLinecap="round"
                strokeDasharray={length}
                strokeDashoffset={length * (1 - value)}
                className="m-ring"
                style={{ "--ring-c": length, "--d": `${delay + i * 110}ms` } as React.CSSProperties}
              />
            )}
          </g>
        );
      })}
      <circle
        cx={middle}
        cy={middle}
        r={pupil}
        className={closed ? "fill-[#1c1917] dark:fill-white" : "fill-[#e7e5e4] dark:fill-white/15"}
      />
      {closed && (
        <circle cx={middle + pupil * 0.35} cy={middle - pupil * 0.35} r={pupil * 0.23} className="fill-white dark:hidden" />
      )}
    </svg>
  );
}
