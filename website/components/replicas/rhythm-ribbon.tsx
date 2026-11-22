import {
  RIBBON_END,
  RIBBON_START,
  blocks,
  categories,
  focusMinutes,
  formatClock24,
  formatHour,
  formatMinutes,
  type DayData,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";

type RhythmRibbonProps = {
  day: DayData;
  from?: number;
  to?: number;
  /** Hour labels under the strip. */
  labels?: boolean;
  /** Extra classes for every other hour label, e.g. to hide them on phones. */
  oddLabelClassName?: string;
  /** Hover a segment to see what it was. */
  interactive?: boolean;
  /** Delay before the draw starts once the surrounding <Reveal> plays, in ms. */
  delay?: number;
  /** Draw duration in ms. */
  duration?: number;
  /** Accessible summary; defaults to one built from the data. */
  label?: string;
  className?: string;
  style?: React.CSSProperties;
};

// The draw uses cubic-bezier(0.45, 0, 0.2, 1). Inverting it lets each break
// tick pop exactly when the reveal edge passes it.
const P1 = { x: 0.45, y: 0 };
const P2 = { x: 0.2, y: 1 };
const bez = (t: number, a: number, b: number) => 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t ** 2 * b + t ** 3;
function timeAtProgress(progress: number) {
  let lo = 0;
  let hi = 1;
  for (let i = 0; i < 24; i++) {
    const t = (lo + hi) / 2;
    if (bez(t, P1.y, P2.y) < progress) lo = t;
    else hi = t;
  }
  return bez((lo + hi) / 2, P1.x, P2.x);
}

/**
 * The rhythm ribbon: one day as a strip. Activity segments are colored by
 * category, idle time shows the faint track, and each completed break is a
 * teal tick above the strip. Size it with CSS variables (--ribbon-h,
 * --ribbon-r, --tick-w, --tick-h, --label-size) when the defaults don't fit.
 */
export function RhythmRibbon({
  day,
  from = RIBBON_START,
  to = RIBBON_END,
  labels = true,
  oddLabelClassName,
  interactive = false,
  delay = 0,
  duration = 1600,
  label,
  className,
  style,
}: RhythmRibbonProps) {
  const span = to - from;
  const pct = (minutes: number) => ((minutes - from) / span) * 100;
  const summary =
    label ??
    `Activity from ${formatHour(from / 60)} to ${formatHour(to / 60)}: ${formatMinutes(focusMinutes(day))} in ${blocks(day).length} stretches, ${day.breaks.length} completed breaks.`;

  return (
    <div
      role="img"
      aria-label={summary}
      className={cn("relative select-none", className)}
      style={{ "--draw": `${duration}ms`, ...style } as React.CSSProperties}
    >
      {/* Completed breaks */}
      <div className="relative" style={{ height: "calc(var(--tick-h, 8px) + var(--tick-gap, 5px))" }}>
        {day.breaks.map((t) => {
          const x = pct(t) / 100;
          return (
            <span
              key={t}
              className="m-pop absolute top-0 rounded-full bg-rest shadow-[0_0_0_1px_var(--rest-edge),0_0_8px_rgb(94_234_212/0.55)]"
              style={
                {
                  left: `${x * 100}%`,
                  width: "var(--tick-w, 3px)",
                  height: "var(--tick-h, 8px)",
                  marginLeft: "calc(var(--tick-w, 3px) / -2)",
                  "--d": `${Math.round(delay + timeAtProgress(x) * duration - 60)}ms`,
                } as React.CSSProperties
              }
            />
          );
        })}
      </div>

      <div className="relative" style={{ height: "var(--ribbon-h, 30px)" }}>
        <div
          className="absolute inset-0 overflow-hidden bg-ribbon-track"
          style={{ borderRadius: "var(--ribbon-r, 8px)" }}
        >
          <div className="m-draw absolute inset-0" style={{ "--d": `${delay}ms` } as React.CSSProperties}>
            {day.segments.map((s, i) => {
              const joined = day.segments[i + 1]?.start === s.end;
              return (
                <span
                  key={s.start}
                  className="absolute inset-y-0 bg-linear-to-b from-white/14 to-transparent to-60%"
                  style={{
                    left: `${pct(s.start)}%`,
                    width: joined
                      ? `calc(${pct(s.end) - pct(s.start)}% - var(--ribbon-gap, 1.5px))`
                      : `${pct(s.end) - pct(s.start)}%`,
                    backgroundColor: categories[s.category].color,
                    borderRadius: "var(--seg-r, 3px)",
                  }}
                />
              );
            })}
          </div>
        </div>

        {/* The light riding the reveal edge. Invisible at rest. */}
        <div className="m-sweep pointer-events-none absolute inset-y-0 left-full" style={{ "--d": `${delay}ms` } as React.CSSProperties} aria-hidden>
          <div
            className="m-sweep-glow absolute -inset-y-1 -left-px w-[2px] rounded-full bg-white shadow-[0_0_10px_3px_rgb(94_234_212/0.6),0_0_28px_8px_rgb(34_197_94/0.35)]"
            style={{ "--d": `${delay}ms` } as React.CSSProperties}
          />
        </div>

        {interactive && (
          <div className="absolute inset-0">
            {day.segments.map((s) => {
              const center = (pct(s.start) + pct(s.end)) / 2;
              return (
                <div
                  key={s.start}
                  className="group/seg absolute inset-y-0"
                  style={{ left: `${pct(s.start)}%`, width: `${pct(s.end) - pct(s.start)}%` }}
                >
                  <span className="absolute -inset-y-0.5 inset-x-0 rounded-[4px] ring-2 ring-foreground/70 opacity-0 transition-opacity group-hover/seg:opacity-100" />
                  <span
                    className={cn(
                      "pointer-events-none absolute bottom-[calc(100%+10px)] z-10 w-max rounded-[8px] border border-border bg-surface px-2.5 py-2 text-[11.5px] leading-snug opacity-0 shadow-float transition-opacity group-hover/seg:opacity-100",
                      center < 18 ? "left-0" : center > 82 ? "right-0" : "left-1/2 -translate-x-1/2",
                    )}
                  >
                    <span className="flex items-center gap-1.5 text-foreground">
                      <span className="size-2 rounded-[2px]" style={{ backgroundColor: categories[s.category].color }} />
                      {s.app} · {categories[s.category].label}
                    </span>
                    <span className="tabular mt-0.5 block font-mono text-[11px] text-muted-foreground">
                      {formatClock24(s.start)}–{formatClock24(s.end)} · {formatMinutes(s.end - s.start)}
                    </span>
                  </span>
                </div>
              );
            })}
          </div>
        )}
      </div>

      {labels && <HourLabels from={from} to={to} oddLabelClassName={oddLabelClassName} />}
    </div>
  );
}

/** Hour marks under a ribbon, in Geist Mono. */
export function HourLabels({
  from = RIBBON_START,
  to = RIBBON_END,
  oddLabelClassName,
  sparseLabelClassName,
  className,
}: {
  from?: number;
  to?: number;
  /** Classes for every other label, e.g. to thin them out on phones. */
  oddLabelClassName?: string;
  /** Classes for all but every fourth label, for very narrow ribbons. */
  sparseLabelClassName?: string;
  className?: string;
}) {
  const hours = Array.from({ length: (to - from) / 60 + 1 }, (_, i) => from / 60 + i);
  return (
    <div
      aria-hidden
      className={cn("relative font-mono text-[var(--label-color,var(--muted-foreground))]", className)}
      style={{
        height: "calc(var(--label-size, 10.5px) * 1.2)",
        marginTop: "var(--label-gap, 7px)",
        fontSize: "var(--label-size, 10.5px)",
      }}
    >
      {hours.map((h, i) => (
        <span
          key={h}
          className={cn(
            "tabular absolute top-0 leading-none whitespace-nowrap",
            i === 0 ? "translate-x-0" : i === hours.length - 1 ? "-translate-x-full" : "-translate-x-1/2",
            i % 2 === 1 && oddLabelClassName,
            i % 4 !== 0 && sparseLabelClassName,
          )}
          style={{ left: `${(i / (hours.length - 1)) * 100}%` }}
        >
          {h === 12 || i === 0 || i === hours.length - 1 ? formatHour(h) : formatHour(h, false)}
        </span>
      ))}
    </div>
  );
}

/** Legend for the categories that appear in a day. */
export function CategoryLegend({ day, className }: { day: DayData; className?: string }) {
  const present = new Set(day.segments.map((s) => s.category));
  return (
    <ul className={cn("flex flex-wrap gap-x-4 gap-y-1.5 text-[12px] text-muted-foreground", className)}>
      {Object.entries(categories)
        .filter(([key]) => present.has(key as keyof typeof categories))
        .map(([key, c]) => (
          <li key={key} className="inline-flex items-center gap-1.5">
            <span className="size-2 rounded-[2px]" style={{ backgroundColor: c.color }} />
            {c.label}
          </li>
        ))}
      <li className="inline-flex items-center gap-1.5">
        <span className="h-2 w-[3px] rounded-full bg-rest shadow-[0_0_0_1px_var(--rest-edge)]" />
        Break taken
      </li>
    </ul>
  );
}
