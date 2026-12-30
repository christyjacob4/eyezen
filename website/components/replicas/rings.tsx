import { cn } from "@/lib/utils";

/** The app's ring colours, for the beads and for text on its dark displays. */
export const ringColors = { focus: "var(--leaf)", rest: "var(--sky)", eyes: "var(--sun)" } as const;
export const ringText = { focus: "text-[#4fd688]", rest: "text-sky", eyes: "text-sun" } as const;

export type RingValues = { focus: number; rest: number; eyes: number };

const allClosed = (rings: RingValues) => rings.focus >= 1 && rings.rest >= 1 && rings.eyes >= 1;

/**
 * The day's three rings of beads around a pupil: Focus outside, Rest in the
 * middle, Eyes inside. The pupil lights up once all three close. Same geometry
 * as the app, made for its dark displays; size it with a class.
 */
export function Rings({
  rings,
  size,
  bead,
  delay = 0,
  className,
}: {
  /** How far along each ring is; 1 is closed. */
  rings: RingValues;
  /** The drawing's own size, which `bead` is measured in. */
  size: number;
  bead: number;
  /** Delay before the rings fill once the surrounding <Reveal> plays, in ms. */
  delay?: number;
  className?: string;
}) {
  const middle = size / 2;
  const outer = middle - bead / 2;
  const step = bead * 1.42;
  const closed = allClosed(rings);
  const room = outer - 2 * step - bead / 2;

  return (
    <svg viewBox={`0 0 ${size} ${size}`} className={cn("shrink-0", className)} aria-hidden>
      {(["focus", "rest", "eyes"] as const).map((name, ring) => {
        const r = outer - ring * step;
        const count = Math.max(6, Math.floor((2 * Math.PI * r) / (bead * 1.24)));
        const filled = Math.min(1, Math.max(0, rings[name])) * count;
        return Array.from({ length: count }, (_, i) => {
          const angle = (2 * Math.PI * i) / count - Math.PI / 2;
          const share = Math.min(1, Math.max(0, filled - i));
          const lit = share > 0.02;
          return (
            <circle
              key={`${name}${i}`}
              cx={(middle + r * Math.cos(angle)).toFixed(2)}
              cy={(middle + r * Math.sin(angle)).toFixed(2)}
              r={((bead / 2) * (0.36 + 0.64 * (lit ? share : 0))).toFixed(2)}
              fill={lit ? ringColors[name] : "rgb(255 249 236 / 0.26)"}
              className={lit ? "m-bead" : undefined}
              style={lit ? ({ "--d": `${delay + ring * 110 + Math.round((i / count) * 900)}ms` } as React.CSSProperties) : undefined}
            />
          );
        });
      })}
      <circle cx={middle} cy={middle} r={((room * (closed ? 1.24 : 0.5)) / 2).toFixed(2)} fill={closed ? "var(--cream)" : "rgb(255 249 236 / 0.26)"} />
    </svg>
  );
}
