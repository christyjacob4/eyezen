import {
  AiProgrammingIcon,
  ArrowDataTransferHorizontalIcon,
  BrainIcon,
  ChartIncreaseIcon,
  Clock01Icon,
  Leaf01Icon,
  Timer02Icon,
  Video01Icon,
} from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";
import { CountUp } from "@/components/motion/count-up";
import { Icon } from "@/components/ui/icon";
import {
  RIBBON_END,
  RIBBON_START,
  appSwitches,
  breaksDue,
  categories,
  claudeSessions,
  claudeTotal,
  dayStats,
  distractionShare,
  formatClock24,
  formatMinutes,
  minutesPerHour,
  peakLabel,
  sampleDay,
  switchesPerHour,
  vsAverage,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";

/**
 * The app's insight cards, with its wording: a tinted icon, a title, a big
 * value, a tiny chart and a one-line detail. All numbers come from the
 * sample day.
 */

type InsightCardProps = {
  icon: IconSvgElement;
  /** Icon color; the tile behind it uses the same color, faintly. */
  tint: string;
  title: string;
  value: React.ReactNode;
  detail: React.ReactNode;
  delay?: number;
  /** "sm" for cards inside the dashboard replica. */
  size?: "sm" | "md";
  className?: string;
  children: React.ReactNode;
};

export function InsightCard({ icon, tint, title, value, detail, delay = 0, size = "md", className, children }: InsightCardProps) {
  const sm = size === "sm";
  return (
    <article
      className={cn(
        "m-rise flex min-w-0 flex-col border border-border bg-surface",
        sm ? "rounded-[12px] p-3.5" : "rounded-[14px] p-5 shadow-block",
        className,
      )}
      style={{ "--d": `${delay}ms` } as React.CSSProperties}
    >
      <div className="flex items-center gap-2">
        <span
          className={cn("grid shrink-0 place-items-center rounded-[7px]", sm ? "size-6" : "size-7")}
          style={{ color: tint, backgroundColor: `${tint}1f` }}
        >
          <Icon icon={icon} size={sm ? 13 : 15} strokeWidth={1.8} />
        </span>
        <h3 className={cn("truncate text-muted-foreground", sm ? "text-[12px]" : "text-[13px]")}>{title}</h3>
      </div>
      <p className={cn("mt-2 leading-tight tracking-[-0.03em] text-foreground", sm ? "text-[20px]" : "text-[26px]")}>{value}</p>
      <div className={cn(sm ? "mt-2.5" : "mt-4")}>{children}</div>
      <p className={cn("mt-auto truncate pt-2.5 text-muted-foreground", sm ? "text-[11.5px]" : "text-[13px]")}>{detail}</p>
    </article>
  );
}

const CHART = "h-9";

/** Focus minutes per hour, peak hour highlighted. */
export function PeakBars({ delay = 0 }: { delay?: number }) {
  const hours = minutesPerHour(sampleDay).filter((h) => h.hour >= 9 && h.hour < 18);
  return (
    <div aria-hidden className={cn("flex items-end gap-[4px]", CHART)}>
      {hours.map((h, i) => (
        <span
          key={h.hour}
          className={cn("m-grow-y flex-1 rounded-t-[3px] rounded-b-[1px]", h.hour === dayStats.peakHour ? "bg-primary" : "bg-foreground/10")}
          style={{ height: `${Math.max(8, (h.minutes / 60) * 100)}%`, "--d": `${delay + 150 + i * 45}ms` } as React.CSSProperties}
        />
      ))}
    </div>
  );
}

/** The day compressed, with the longest unbroken stretch lit up. */
export function LongestStretch({ delay = 0 }: { delay?: number }) {
  const span = RIBBON_END - RIBBON_START;
  const pct = (m: number) => ((m - RIBBON_START) / span) * 100;
  const from = dayStats.longestFrom;
  const to = from + dayStats.longest;
  return (
    <div aria-hidden className={cn("flex flex-col justify-center", CHART)}>
      <div className="relative h-3 overflow-hidden rounded-[4px] bg-ribbon-track">
        <div className="m-draw absolute inset-0" style={{ "--d": `${delay + 150}ms`, "--draw": "1100ms" } as React.CSSProperties}>
          {sampleDay.segments.map((s) => (
            <span
              key={s.start}
              className={cn("absolute inset-y-0 rounded-[2px]", (s.start < from || s.end > to) && "opacity-25")}
              style={{ left: `${pct(s.start)}%`, width: `${pct(s.end) - pct(s.start)}%`, backgroundColor: categories[s.category].color }}
            />
          ))}
        </div>
      </div>
      <span
        className="tabular m-fade mt-1.5 font-mono text-[10px] whitespace-nowrap text-muted-foreground"
        style={{ marginLeft: `${pct(from)}%`, "--d": `${delay + 900}ms` } as React.CSSProperties}
      >
        {formatClock24(from)}–{formatClock24(to)}
      </span>
    </div>
  );
}

/** A single filled bar for a share. */
export function ShareBar({ percent, color, delay = 0 }: { percent: number; color: string; delay?: number }) {
  return (
    <div aria-hidden className={cn("flex items-center", CHART)}>
      <div className="h-2.5 w-full overflow-hidden rounded-full bg-ribbon-track">
        <div
          className="m-grow-x h-full rounded-full"
          style={{ width: `${percent}%`, backgroundColor: color, "--d": `${delay + 200}ms` } as React.CSSProperties}
        />
      </div>
    </div>
  );
}

/** One dot per break that came up: teal when taken, hollow when skipped. */
export function BreakDots({ delay = 0 }: { delay?: number }) {
  return (
    <ul aria-hidden className={cn("grid grid-cols-15 content-center gap-[4px]", CHART)}>
      {Array.from({ length: breaksDue }, (_, i) => {
        const taken = i !== 9; // the one skipped break
        return (
          <li
            key={i}
            className={cn(
              "m-pop aspect-square w-full max-w-3 rounded-full",
              taken ? "bg-rest shadow-[0_0_0_1px_var(--rest-edge)] dark:shadow-[0_0_8px_rgb(94_234_212/0.45)]" : "border border-dashed border-foreground/30",
            )}
            style={{ "--d": `${delay + 200 + i * 50}ms` } as React.CSSProperties}
          />
        );
      })}
    </ul>
  );
}

/** Today against the recent daily average. */
export function AverageBars({ delay = 0 }: { delay?: number }) {
  const max = Math.max(dayStats.focus, dayStats.average);
  const rows = [
    { label: "Avg", minutes: dayStats.average, className: "bg-foreground/20" },
    { label: "Today", minutes: dayStats.focus, className: "bg-primary" },
  ];
  return (
    <div aria-hidden className={cn("flex flex-col justify-center gap-1.5", CHART)}>
      {rows.map((row, i) => (
        <div key={row.label} className="grid grid-cols-[2.5rem_minmax(0,1fr)_3.25rem] items-center gap-2 font-mono text-[10px] text-muted-foreground">
          <span>{row.label}</span>
          <span className="h-2 overflow-hidden rounded-full bg-ribbon-track">
            <span
              className={cn("m-grow-x block h-full rounded-full", row.className)}
              style={{ width: `${(row.minutes / max) * 100}%`, "--d": `${delay + 200 + i * 120}ms` } as React.CSSProperties}
            />
          </span>
          <span className="tabular text-right">{formatMinutes(row.minutes)}</span>
        </div>
      ))}
    </div>
  );
}

/** The day's Claude Code sessions as one split bar. */
export function SessionSplit({ delay = 0 }: { delay?: number }) {
  const shades = ["bg-[#F97316]", "bg-[#F97316]/60", "bg-[#F97316]/30"];
  return (
    <div aria-hidden className={cn("flex flex-col justify-center", CHART)}>
      <div className="m-draw flex h-2.5 gap-[2px] overflow-hidden rounded-full" style={{ "--d": `${delay + 200}ms`, "--draw": "900ms" } as React.CSSProperties}>
        {claudeSessions.map((s, i) => (
          <span key={s.project} className={cn("h-full", shades[i])} style={{ flexGrow: s.minutes, flexBasis: 0 }} />
        ))}
      </div>
      <div className="mt-1.5 flex gap-3 overflow-hidden font-mono text-[10px] whitespace-nowrap text-muted-foreground">
        {claudeSessions.map((s, i) => (
          <span key={s.project} className="inline-flex items-center gap-1">
            <span className={cn("size-1.5 rounded-full", shades[i])} />
            {s.project}
          </span>
        ))}
      </div>
    </div>
  );
}

/** App switches per hour, 9 AM to 6 PM. */
export function SwitchBars({ delay = 0 }: { delay?: number }) {
  const max = Math.max(...dayStats.switchesByHour);
  return (
    <div aria-hidden className={cn("flex items-end gap-[4px]", CHART)}>
      {dayStats.switchesByHour.map((n, i) => (
        <span
          key={i}
          className="m-grow-y flex-1 rounded-t-[3px] rounded-b-[1px] bg-[#3B82F6]/45"
          style={{ height: `${(n / max) * 100}%`, "--d": `${delay + 150 + i * 45}ms` } as React.CSSProperties}
        />
      ))}
    </div>
  );
}

type CardProps = { delay?: number; size?: "sm" | "md"; className?: string };

export const PeakFocusCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={Clock01Icon}
    tint="#22C55E"
    title="Peak focus"
    value={peakLabel}
    detail={`${dayStats.peakMinutes} min of focused work`}
  >
    <PeakBars delay={delay} />
  </InsightCard>
);

export const LongestFocusCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={Timer02Icon}
    tint="#F59E0B"
    title="Longest focus"
    value={<CountUp value={dayStats.longest} format="duration" delay={delay + 150} />}
    detail="in one stretch, quick glances aside"
  >
    <LongestStretch delay={delay} />
  </InsightCard>
);

export const DeepWorkCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={BrainIcon}
    tint="#8B5CF6"
    title="Deep work"
    value={<CountUp value={dayStats.deepWork} suffix="%" delay={delay + 150} />}
    detail="of focus in 25-minute-plus blocks"
  >
    <ShareBar percent={dayStats.deepWork} color={categories.meetings.color} delay={delay} />
  </InsightCard>
);

export const BreaksTakenCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={Leaf01Icon}
    tint="#14B8A6"
    title="Breaks taken"
    value={<CountUp value={dayStats.breaksTaken} suffix={` of ${breaksDue}`} delay={delay + 150} duration={1200} />}
    detail={`${dayStats.eyesRested}% of the breaks that came up`}
  >
    <BreakDots delay={delay} />
  </InsightCard>
);

export const AverageCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={ChartIncreaseIcon}
    tint="#22C55E"
    title="vs. your average"
    value={<CountUp value={vsAverage} prefix="+" suffix="%" delay={delay + 150} />}
    detail={`${formatMinutes(dayStats.focus)} focused against ${formatMinutes(dayStats.average)} a day`}
  >
    <AverageBars delay={delay} />
  </InsightCard>
);

export const ClaudeCodeCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={AiProgrammingIcon}
    tint="#F97316"
    title="Claude Code"
    value={<CountUp value={claudeTotal} format="duration" delay={delay + 150} />}
    detail={`active across ${claudeSessions.length} sessions`}
  >
    <SessionSplit delay={delay} />
  </InsightCard>
);

export const TopDistractionCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={Video01Icon}
    tint="#EF4444"
    title="Top distraction"
    value={dayStats.topDistraction.domain}
    detail={`${formatMinutes(dayStats.topDistraction.minutes)}, ${distractionShare}% of your screen time`}
  >
    <ShareBar percent={distractionShare} color={categories.entertainment.color} delay={delay} />
  </InsightCard>
);

export const AppSwitchesCard = ({ delay = 0, ...props }: CardProps) => (
  <InsightCard
    {...props}
    delay={delay}
    icon={ArrowDataTransferHorizontalIcon}
    tint="#3B82F6"
    title="App switches"
    value={<CountUp value={appSwitches} delay={delay + 150} />}
    detail={`about ${switchesPerHour} an hour`}
  >
    <SwitchBars delay={delay} />
  </InsightCard>
);
