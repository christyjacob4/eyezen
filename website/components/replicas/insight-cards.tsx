import { CountUp } from "@/components/motion/count-up";
import {
  blocks,
  breaksDue,
  dayStats,
  distractionShare,
  formatMinutes,
  minutesPerHour,
  peakLabel,
  sampleDay,
  topApps,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { DotBar, DotColumns } from "./app-dots";

/**
 * The app's insight cards, with its wording: a flat block of colour with a
 * title, a big value, a tiny chart in dots and a line of detail. All numbers
 * come from the sample day.
 */
function InsightCard({
  paint,
  title,
  value,
  detail,
  delay,
  children,
}: {
  paint: string;
  title: string;
  value: React.ReactNode;
  detail: string;
  delay: number;
  children: React.ReactNode;
}) {
  return (
    <article className={cn("m-rise flex min-w-0 flex-col rounded-[10px] p-[15px] text-ink", paint)} style={{ "--d": `${delay}ms` } as React.CSSProperties}>
      <h3 className="text-[12.5px] text-ink/84">{title}</h3>
      <p className="app-title mt-0.5 text-[33px] leading-[1.15] whitespace-nowrap">{value}</p>
      <div className="flex h-[34px] flex-col justify-center gap-1.5 my-2.5">{children}</div>
      <p className="text-[12px] leading-snug text-ink/84">{detail}</p>
    </article>
  );
}

const quiet = "rgb(23 33 28 / 0.35)";
const runs = blocks(sampleDay);
/** The day's unbroken stretches, in order. */
const stretches = runs.map((b) => b.end - b.start);
const top = topApps[0];
const topByHour = minutesPerHour({ ...sampleDay, segments: sampleDay.segments.filter((s) => s.app === top.app) }, 6 * 60, 22 * 60).map((h) => h.minutes);

export function InsightCards({ delay = 0 }: { delay?: number }) {
  const at = (i: number) => delay + i * 80;
  return (
    <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
      <InsightCard paint="bg-sky" title="Peak focus" value={peakLabel} detail={`${dayStats.peakMinutes} min of focused work`} delay={at(0)}>
        <DotColumns values={minutesPerHour(sampleDay, 6 * 60, 22 * 60).map((h) => h.minutes)} strong={(_, i) => i + 6 === dayStats.peakHour} delay={at(0)} />
      </InsightCard>
      <InsightCard
        paint="bg-leaf"
        title="Longest focus"
        value={<CountUp value={dayStats.longest} format="duration" delay={at(1) + 150} />}
        detail="in one stretch, quick glances aside"
        delay={at(1)}
      >
        <DotColumns values={stretches} strong={(minutes) => minutes === dayStats.longest} delay={at(1)} />
      </InsightCard>
      <InsightCard
        paint="bg-sun"
        title="Deep work"
        value={<CountUp value={dayStats.deepWork} suffix="%" delay={at(2) + 150} />}
        detail="of focus came in 25-minute-plus blocks"
        delay={at(2)}
      >
        <DotColumns values={stretches} strong={(minutes) => minutes >= 25} delay={at(2)} />
      </InsightCard>
      <InsightCard
        paint="bg-pale"
        title="Breaks taken"
        value={<CountUp value={dayStats.breaksTaken} suffix={` of ${breaksDue}`} delay={at(3) + 150} duration={1200} />}
        detail={`${dayStats.eyesRested}% of the breaks that came up`}
        delay={at(3)}
      >
        <DotBar fraction={dayStats.breaksTaken / breaksDue} count={breaksDue} unlit={quiet} delay={at(3)} className="max-w-[210px]" />
      </InsightCard>
      <InsightCard
        paint="bg-leaf"
        title="Most used app"
        value={top.app}
        detail={`${formatMinutes(top.minutes)}, ${Math.round((top.minutes / dayStats.screenTime) * 100)}% of your screen time`}
        delay={at(4)}
      >
        <DotColumns values={topByHour} strong={(minutes) => minutes === Math.max(...topByHour)} delay={at(4)} />
      </InsightCard>
      <InsightCard
        paint="bg-sun"
        title="Top distraction"
        value={dayStats.topDistraction.domain}
        detail={`${formatMinutes(dayStats.topDistraction.minutes)}, ${distractionShare}% of your screen time`}
        delay={at(5)}
      >
        <DotBar fraction={distractionShare / 100} count={27} unlit={quiet} delay={at(5)} />
      </InsightCard>
    </div>
  );
}
