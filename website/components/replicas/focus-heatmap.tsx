import { HEATMAP_WEEKS, heatmap } from "@/lib/sample-data";
import { cn } from "@/lib/utils";

const levelClass = ["bg-heat-0", "bg-heat-1", "bg-heat-2", "bg-heat-3", "bg-heat-4"];
const levelText = ["No focus", "Under 1 hour", "1 to 3 hours", "3 to 5 hours", "5 hours or more"];
const rowLabels = ["Mon", "", "Wed", "", "Fri", "", "Sun"];

const fmt = (minutes: number) => {
  if (minutes === 0) return "no focus";
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  return h ? `${h}h ${m}m` : `${m}m`;
};

/**
 * The focus heatmap: 26 weeks by 7 days, each square shaded by focus hours.
 * Cells shrink below 12 px on narrow screens so the grid never scrolls.
 */
export function FocusHeatmap({ delay = 0, className }: { delay?: number; className?: string }) {
  const last = heatmap.cells.length - 1;

  return (
    <div
      role="img"
      aria-label={`Sample focus heatmap for the last 26 weeks: ${heatmap.totalHours} hours of focus across ${heatmap.activeDays} days.`}
      className={cn("grid min-w-0 gap-[3px]", className)}
      style={{ gridTemplateColumns: `auto repeat(${HEATMAP_WEEKS}, minmax(0, 12px))`, gridTemplateRows: "auto repeat(7, auto)" }}
    >
      {heatmap.months.map((m) => (
        <span
          key={m.col}
          aria-hidden
          className="pb-1 font-mono text-[10.5px] leading-none whitespace-nowrap text-muted-foreground"
          style={{ gridColumn: `${m.col + 2} / span 3`, gridRow: 1 }}
        >
          {m.label}
        </span>
      ))}

      {rowLabels.map((label, i) =>
        label ? (
          <span
            key={label}
            aria-hidden
            className="flex items-center pr-1.5 font-mono text-[10px] leading-none text-muted-foreground"
            style={{ gridColumn: 1, gridRow: i + 2 }}
          >
            {label}
          </span>
        ) : null,
      )}

      {heatmap.cells.map((cell, i) => (
        <span
          key={i}
          title={`${cell.label}: ${fmt(cell.minutes)}`}
          className={cn(
            "m-cell aspect-square rounded-[3px] shadow-[inset_0_0_0_1px_rgb(28_25_23/0.05)] dark:shadow-[inset_0_0_0_1px_rgb(255_255_255/0.03)]",
            levelClass[cell.level],
            i === last && "ring-[1.5px] ring-foreground/55 ring-offset-1 ring-offset-surface",
          )}
          style={{ gridColumn: cell.col + 2, gridRow: cell.row + 2, "--d": `${delay + cell.col * 26 + cell.row * 18}ms` } as React.CSSProperties}
        />
      ))}
    </div>
  );
}

export function HeatmapLegend({ className }: { className?: string }) {
  return (
    <div className={cn("flex items-center gap-1.5 text-[11.5px] text-muted-foreground", className)}>
      <span>Less</span>
      <ul className="flex gap-[3px]">
        {levelClass.map((cls, i) => (
          <li key={cls} className={cn("size-[11px] rounded-[3px] shadow-[inset_0_0_0_1px_rgb(28_25_23/0.05)] dark:shadow-[inset_0_0_0_1px_rgb(255_255_255/0.03)]", cls)}>
            <span className="sr-only">{levelText[i]}</span>
          </li>
        ))}
      </ul>
      <span>More</span>
    </div>
  );
}
