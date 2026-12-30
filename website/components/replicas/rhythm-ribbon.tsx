import { dotPaths } from "@/lib/dots/rows";
import {
  type Category,
  type DayData,
  RIBBON_END,
  RIBBON_START,
  blocks,
  categories,
  categoryOrder,
  focusMinutes,
  formatHour,
  formatMinutes,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";

type RhythmRibbonProps = {
  day: DayData;
  from?: number;
  to?: number;
  /** Dots across, a slice of the day each, and dots down. */
  columns: number;
  rows: number;
  /** A dot where nothing happened, and one for a break. */
  unlit?: string;
  tick?: string;
  /** Hour labels under the strip. */
  labels?: boolean;
  /** Extra classes for every other hour label, e.g. to hide them on phones. */
  oddLabelClassName?: string;
  /** Delay before the draw starts once the surrounding <Reveal> plays, in ms. */
  delay?: number;
  className?: string;
};

/** The category with most of the minutes from `a` to `b`, unless it's under a quarter of them. */
function mostOf(day: DayData, a: number, b: number): Category | null {
  const totals = new Map<Category, number>();
  for (const s of day.segments) {
    const time = Math.min(s.end, b) - Math.max(s.start, a);
    if (time > 0) totals.set(s.category, (totals.get(s.category) ?? 0) + time);
  }
  const [top] = [...totals].sort((x, y) => y[1] - x[1]);
  return top && top[1] >= (b - a) * 0.25 ? top[0] : null;
}

const letter = (category: Category) => String.fromCharCode(97 + categoryOrder.indexOf(category));

/**
 * One day as a strip of dots: each column a slice of time in the colour of
 * what had most of it, with breaks marked above.
 */
export function RhythmRibbon({
  day,
  from = RIBBON_START,
  to = RIBBON_END,
  columns,
  rows,
  unlit = "color-mix(in srgb, currentColor 22%, transparent)",
  tick = "#c79400",
  labels = true,
  oddLabelClassName,
  delay = 0,
  className,
}: RhythmRibbonProps) {
  const slice = (to - from) / columns;
  const strip = Array.from({ length: columns }, (_, i) => mostOf(day, from + i * slice, from + (i + 1) * slice));
  const row = strip.map((c) => (c ? letter(c) : "-")).join("");
  const ticks = [...new Set(day.breaks.map((t) => Math.min(columns - 1, Math.max(0, Math.floor((t - from) / slice)))))];

  return (
    <div className={cn("relative select-none", className)}>
      <div className="m-draw" style={{ "--d": `${delay}ms` } as React.CSSProperties}>
        <svg
          viewBox={`0 0 ${columns} ${rows + 1.5}`}
          role="img"
          aria-label={`Activity from ${formatHour(from / 60)} to ${formatHour(to / 60)}: ${formatMinutes(focusMinutes(day))} in ${blocks(day).length} stretches, ${day.breaks.length} completed breaks.`}
          className="block w-full"
        >
          {dotPaths(Array.from({ length: rows }, () => row), 0, 1.5).map(([ink, d]) => (
            <path
              key={ink}
              d={d}
              stroke={ink === "-" ? unlit : categories[categoryOrder[ink.charCodeAt(0) - 97]].color}
              strokeWidth={ink === "-" ? 0.28 : 0.86}
              strokeLinecap="round"
              strokeDasharray="0 1"
              fill="none"
            />
          ))}
          {ticks.map((column) => (
            <circle key={column} cx={column + 0.5} cy={0.5} r={0.43} fill={tick} />
          ))}
        </svg>
      </div>
      {labels && <HourLabels from={from} to={to} oddLabelClassName={oddLabelClassName} />}
    </div>
  );
}

/** Hour marks under a ribbon. */
function HourLabels({ from, to, oddLabelClassName }: { from: number; to: number; oddLabelClassName?: string }) {
  const hours = Array.from({ length: (to - from) / 60 + 1 }, (_, i) => from / 60 + i);
  return (
    <div
      aria-hidden
      className="relative font-medium text-[var(--label-color)]"
      style={{ height: "calc(var(--label-size, 10.5px) * 1.2)", marginTop: "var(--label-gap, 7px)", fontSize: "var(--label-size, 10.5px)" }}
    >
      {hours.map((h, i) => (
        <span
          key={h}
          className={cn(
            "tabular absolute top-0 leading-none whitespace-nowrap",
            i === 0 ? "translate-x-0" : i === hours.length - 1 ? "-translate-x-full" : "-translate-x-1/2",
            i % 2 === 1 && oddLabelClassName,
          )}
          style={{ left: `${(i / (hours.length - 1)) * 100}%` }}
        >
          {formatHour(h)}
        </span>
      ))}
    </div>
  );
}
