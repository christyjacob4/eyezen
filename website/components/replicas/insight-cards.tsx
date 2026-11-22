import { CountUp } from "@/components/motion/count-up";
import {
  RIBBON_END,
  RIBBON_START,
  categories,
  claudeSessions,
  claudeTotal,
  dayStats,
  formatClock24,
  formatMinutes,
  minutesPerHour,
  peakLabel,
  sampleDay,
  weekStats,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";

/**
 * Short, personal insight cards, each with a tiny chart. They share the
 * sample day and week with the Focus Card and the dashboard.
 */

type InsightCardProps = {
  label: string;
  value: React.ReactNode;
  note: React.ReactNode;
  chip?: React.ReactNode;
  delay?: number;
  className?: string;
  children: React.ReactNode;
};

export function InsightCard({ label, value, note, chip, delay = 0, className, children }: InsightCardProps) {
  return (
    <article
      className={cn("m-rise flex flex-col rounded-[14px] border border-border bg-surface p-5 shadow-block", className)}
      style={{ "--d": `${delay}ms` } as React.CSSProperties}
    >
      <div className="flex items-start justify-between gap-3">
        <h3 className="text-[13px] text-muted-foreground">{label}</h3>
        {chip}
      </div>
      <p className="mt-1.5 text-[26px] leading-tight tracking-[-0.03em] text-foreground">{value}</p>
      <p className="mt-1 text-[13px] leading-snug text-muted-foreground text-pretty">{note}</p>
      <div className="mt-auto pt-5">{children}</div>
    </article>
  );
}

export function DeltaChip({ value, className }: { value: string; className?: string }) {
  const down = value.startsWith("−") || value.startsWith("-");
  return (
    <span
      className={cn(
        "tabular inline-flex shrink-0 items-center gap-0.5 rounded-full px-2 py-0.5 font-mono text-[11.5px]",
        down ? "bg-[#ef4444]/10 text-[#b91c1c] dark:text-[#f87171]" : "bg-primary-soft text-primary-ink",
        className,
      )}
    >
      {down ? "↓" : "↑"} {value.replace(/^[−+-]/, "")}
    </span>
  );
}

/** Minutes per hour, peak hour highlighted. */
export function PeakBars({ delay = 0 }: { delay?: number }) {
  const hours = minutesPerHour(sampleDay).filter((h) => h.hour >= 9 && h.hour < 18);
  return (
    <div aria-hidden>
      <div className="flex h-14 items-end gap-[5px]">
        {hours.map((h, i) => (
          <span
            key={h.hour}
            className={cn("m-grow-y flex-1 rounded-t-[4px] rounded-b-[2px]", h.hour === dayStats.peakHour ? "bg-primary" : "bg-foreground/10")}
            style={{ height: `${Math.max(6, (h.minutes / 60) * 100)}%`, "--d": `${delay + 150 + i * 45}ms` } as React.CSSProperties}
          />
        ))}
      </div>
      <div className="mt-1.5 flex justify-between font-mono text-[10px] text-muted-foreground">
        <span>9 AM</span>
        <span>6 PM</span>
      </div>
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
    <div aria-hidden>
      <div className="relative h-3.5 overflow-hidden rounded-[5px] bg-ribbon-track">
        <div className="m-draw absolute inset-0" style={{ "--d": `${delay + 150}ms`, "--draw": "1100ms" } as React.CSSProperties}>
          {sampleDay.segments.map((s) => {
            const inside = s.start >= from && s.end <= to;
            return (
              <span
                key={s.start}
                className={cn("absolute inset-y-0 rounded-[2px]", !inside && "opacity-25")}
                style={{
                  left: `${pct(s.start)}%`,
                  width: `${pct(s.end) - pct(s.start)}%`,
                  backgroundColor: categories[s.category].color,
                }}
              />
            );
          })}
        </div>
      </div>
      <div className="relative mt-1.5 h-4">
        <span
          className="m-fade absolute top-0 h-1.5 rounded-b-[3px] border-x border-b border-foreground/35"
          style={{ left: `${pct(from)}%`, width: `${pct(to) - pct(from)}%`, "--d": `${delay + 900}ms` } as React.CSSProperties}
        />
        <span
          className="tabular m-fade absolute top-2 font-mono text-[10px] whitespace-nowrap text-muted-foreground"
          style={{ left: `${pct(from)}%`, "--d": `${delay + 900}ms` } as React.CSSProperties}
        >
          {formatClock24(from)}–{formatClock24(to)}
        </span>
      </div>
    </div>
  );
}

/** A single filled bar for a share. */
export function ShareBar({ percent, color, delay = 0 }: { percent: number; color: string; delay?: number }) {
  return (
    <div aria-hidden>
      <div className="h-2.5 overflow-hidden rounded-full bg-ribbon-track">
        <div
          className="m-grow-x h-full rounded-full"
          style={{ width: `${percent}%`, backgroundColor: color, "--d": `${delay + 200}ms` } as React.CSSProperties}
        />
      </div>
      <div className="mt-1.5 flex justify-between font-mono text-[10px] text-muted-foreground">
        <span>0%</span>
        <span>100%</span>
      </div>
    </div>
  );
}

/** One dot per break due: teal when taken, hollow when skipped. */
export function BreakDots({ delay = 0 }: { delay?: number }) {
  return (
    <ul aria-hidden className="grid grid-cols-15 gap-[4px]">
      {Array.from({ length: dayStats.breaksDue }, (_, i) => {
        const taken = i !== 9; // one skipped in the afternoon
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

/** This week against last week, day by day. */
export function WeekSparkline({ delay = 0 }: { delay?: number }) {
  const w = 200;
  const h = 56;
  const max = Math.max(...weekStats.thisWeek, ...weekStats.lastWeekDays);
  const points = (values: number[]) =>
    values.map((v, i) => `${(i / (values.length - 1)) * w},${h - 4 - (v / max) * (h - 8)}`).join(" ");
  const thisWeek = points(weekStats.thisWeek);
  const lastPoint = thisWeek.split(" ").at(-1)!.split(",").map(Number);

  return (
    <div aria-hidden>
      <div className="m-draw" style={{ "--d": `${delay + 200}ms`, "--draw": "1300ms" } as React.CSSProperties}>
        <svg viewBox={`0 0 ${w} ${h}`} className="h-14 w-full overflow-visible" preserveAspectRatio="none">
          <polyline
            points={points(weekStats.lastWeekDays)}
            fill="none"
            strokeWidth="1.5"
            strokeDasharray="3 4"
            vectorEffect="non-scaling-stroke"
            className="stroke-foreground/25"
          />
          <polyline
            points={thisWeek}
            fill="none"
            strokeWidth="2.25"
            strokeLinecap="round"
            strokeLinejoin="round"
            vectorEffect="non-scaling-stroke"
            className="stroke-primary"
          />
        </svg>
      </div>
      <div className="relative -mt-14 h-14">
        <span
          className="m-pop absolute size-2.5 -translate-x-1/2 -translate-y-1/2 rounded-full bg-primary ring-4 ring-primary-soft"
          style={{ left: `${(lastPoint[0] / w) * 100}%`, top: `${(lastPoint[1] / h) * 100}%`, "--d": `${delay + 1300}ms` } as React.CSSProperties}
        />
      </div>
      <div className="mt-1.5 flex justify-between font-mono text-[10px] text-muted-foreground">
        <span>Mon</span>
        <span className="inline-flex items-center gap-3">
          <span className="inline-flex items-center gap-1">
            <span className="h-0.5 w-3 rounded-full bg-primary" />
            This week
          </span>
          <span className="inline-flex items-center gap-1">
            <span className="h-0 w-3 border-t border-dashed border-foreground/40" />
            Last
          </span>
        </span>
        <span>Sun</span>
      </div>
    </div>
  );
}

/** Claude Code sessions as bars. */
export function SessionBars({ delay = 0 }: { delay?: number }) {
  const max = claudeSessions[0].minutes;
  return (
    <ul className="space-y-2.5">
      {claudeSessions.map((s, i) => (
        <li key={s.project} className="grid grid-cols-[minmax(0,7rem)_minmax(0,1fr)_auto] items-center gap-3 max-sm:grid-cols-[auto_minmax(0,1fr)_auto]">
          <span className="justify-self-start truncate rounded-[6px] bg-surface-2 px-2 py-0.5 font-mono text-[11.5px] text-foreground">{s.project}</span>
          <span className="h-2 overflow-hidden rounded-full bg-ribbon-track">
            <span
              className="m-grow-x block h-full rounded-full bg-primary"
              style={{ width: `${(s.minutes / max) * 100}%`, opacity: 1 - i * 0.22, "--d": `${delay + 200 + i * 90}ms` } as React.CSSProperties}
            />
          </span>
          <span className="tabular w-12 text-right font-mono text-[12px] text-muted-foreground">{formatMinutes(s.minutes)}</span>
        </li>
      ))}
    </ul>
  );
}

/** The full set of insight cards for the sample day. */
export function InsightCards({ delay = 0, className }: { delay?: number; className?: string }) {
  const youtubeShare = Math.round((dayStats.topDistraction.minutes / dayStats.focus) * 100);
  const d = (i: number) => delay + i * 70;

  return (
    <div className={cn("grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-12", className)}>
      <InsightCard
        className="lg:col-span-3"
        delay={d(0)}
        label="Peak focus"
        value={peakLabel}
        note="Your sharpest hour today: a full 60 minutes on task."
      >
        <PeakBars delay={d(0)} />
      </InsightCard>

      <InsightCard
        className="lg:col-span-3"
        delay={d(1)}
        label="Longest streak"
        value={<CountUp value={dayStats.longest} format="duration" delay={d(1) + 150} />}
        note="One unbroken stretch, with five breaks along the way."
      >
        <LongestStretch delay={d(1)} />
      </InsightCard>

      <InsightCard
        className="lg:col-span-3"
        delay={d(2)}
        label="Deep work"
        value={<CountUp value={dayStats.deepWork} suffix="%" delay={d(2) + 150} />}
        note="of focus came in blocks of 25 minutes or more."
      >
        <ShareBar percent={dayStats.deepWork} color={categories.coding.color} delay={d(2)} />
      </InsightCard>

      <InsightCard
        className="lg:col-span-3"
        delay={d(3)}
        label="Breaks taken"
        value={<CountUp value={dayStats.breaksTaken} suffix={` of ${dayStats.breaksDue}`} delay={d(3) + 150} duration={1200} />}
        note="One skipped mid-afternoon. Everything else, eyes up."
      >
        <BreakDots delay={d(3)} />
      </InsightCard>

      <InsightCard
        className="lg:col-span-3"
        delay={d(4)}
        label="Top distraction"
        value={
          <>
            YouTube, <CountUp value={dayStats.topDistraction.minutes} suffix="m" delay={d(4) + 150} />
          </>
        }
        note={`${youtubeShare}% of your tracked time, mostly after 3 PM.`}
      >
        <ShareBar percent={youtubeShare} color={categories.entertainment.color} delay={d(4)} />
      </InsightCard>

      <InsightCard
        className="sm:col-span-2 lg:col-span-6"
        delay={d(5)}
        label="Claude Code"
        value={
          <>
            <CountUp value={claudeTotal} format="duration" delay={d(5) + 150} />
            <span className="text-muted-foreground"> across {claudeSessions.length} sessions</span>
          </>
        }
        note="Read locally from ~/.claude: which project, and what each session was about."
      >
        <SessionBars delay={d(5)} />
      </InsightCard>

      <InsightCard
        className="sm:col-span-2 lg:col-span-3"
        delay={d(6)}
        label="vs last week"
        value={<CountUp value={weekStats.delta} prefix="+" suffix="%" delay={d(6) + 150} />}
        note={`${formatMinutes(weekStats.focus)} this week, up from ${formatMinutes(weekStats.lastWeek)}.`}
        chip={<DeltaChip value={`+${weekStats.delta}%`} />}
      >
        <WeekSparkline delay={d(6)} />
      </InsightCard>
    </div>
  );
}

