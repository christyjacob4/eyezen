import { AiProgrammingIcon, AppWindowMacIcon, BrowserIcon, SlidersHorizontalIcon } from "@hugeicons/core-free-icons";
import { CountUp } from "@/components/motion/count-up";
import { ReplayButton, Reveal } from "@/components/motion/reveal";
import { DashboardWindow } from "@/components/replicas/dashboard-window";
import { FocusHeatmap, HeatmapLegend } from "@/components/replicas/focus-heatmap";
import { InsightCards } from "@/components/replicas/insight-cards";
import { ScoreRing } from "@/components/replicas/score-ring";
import { Icon } from "@/components/ui/icon";
import { Section, SectionHeader } from "@/components/ui/section";
import { dayStats, formatMinutes, heatmap } from "@/lib/sample-data";

const details = [
  {
    icon: AppWindowMacIcon,
    title: "Apps and windows",
    text: "The app in front, plus window titles for editors and terminals. Idle time is left out.",
  },
  {
    icon: BrowserIcon,
    title: "Browser tabs",
    text: "The active tab's site and title in Chrome, Safari, Arc, Brave, Edge and Dia.",
  },
  {
    icon: AiProgrammingIcon,
    title: "Claude Code sessions",
    text: "Which project and what each session was about, read locally from ~/.claude.",
  },
  {
    icon: SlidersHorizontalIcon,
    title: "You decide what counts",
    text: "Exclude any app, or switch to domains only and drop page titles altogether.",
  },
];

export function Insights() {
  return (
    <Section id="insights" labelledBy="insights-title" className="border-t border-border bg-surface-2/50">
      <SectionHeader
        id="insights-title"
        title="See where your day actually went"
        description="Eyezen keeps a quiet log of what you worked on: apps, sites, and the Claude Code sessions behind them, next to your focus time, breaks and streaks."
      />

      <Reveal className="mt-14">
        <DashboardWindow />
        <p className="mt-3 text-[13px] text-muted-foreground">
          Sample data, shown for illustration. Hover the ribbon to see each stretch.
        </p>
      </Reveal>

      <Reveal className="mt-16">
        <div className="flex flex-wrap items-end justify-between gap-3">
          <div>
            <h3 className="text-[20px] tracking-[-0.02em] text-foreground">Insights that sound like you</h3>
            <p className="mt-1 max-w-[56ch] text-[14px] leading-relaxed text-muted-foreground">
              Eyezen turns the log into a few plain facts about your day and your last six months. Sample data.
            </p>
          </div>
          <ReplayButton className="-mr-2.5" />
        </div>

        <div className="mt-6 grid grid-cols-1 gap-3 lg:grid-cols-12">
          <article className="m-rise flex flex-col rounded-[14px] border border-border bg-surface p-5 shadow-block sm:p-6 lg:col-span-8">
            <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-2">
              <h3 className="text-[13px] text-muted-foreground">Focus, last 26 weeks</h3>
              <HeatmapLegend />
            </div>
            <div className="my-auto grid grid-cols-1 items-center gap-6 pt-6 pb-2 md:grid-cols-[minmax(0,auto)_minmax(0,1fr)] md:gap-12">
              <FocusHeatmap delay={150} />
              <dl className="grid grid-cols-3 gap-4 md:grid-cols-1 md:gap-4">
                <HeatStat label="Focused" delay={250}>
                  <CountUp value={heatmap.totalHours} suffix=" h" delay={250} />
                </HeatStat>
                <HeatStat label="Active days" delay={320}>
                  <CountUp value={heatmap.activeDays} delay={320} />
                </HeatStat>
                <HeatStat label="Current streak" delay={390}>
                  <CountUp value={dayStats.streakDays} suffix=" days" delay={390} duration={900} />
                </HeatStat>
              </dl>
            </div>
            <p className="m-fade mt-4 border-t border-border pt-4 text-[13px] text-muted-foreground" style={{ "--d": "900ms" } as React.CSSProperties}>
              <span className="text-foreground">{heatmap.bestWeekday.day}s are your deep-work days</span>, averaging{" "}
              {formatMinutes(heatmap.bestWeekday.average)}. August had a week off, and it shows.
            </p>
          </article>

          <article
            className="m-rise flex flex-col items-center justify-center gap-5 rounded-[14px] border border-border bg-surface p-6 text-center shadow-block sm:flex-row sm:text-left lg:col-span-4 lg:flex-col lg:text-center"
            style={{ "--d": "80ms" } as React.CSSProperties}
          >
            <ScoreRing
              value={dayStats.eyesRested}
              size={148}
              stroke={12}
              delay={250}
              caption="of 100"
              numberClassName="text-[48px]"
            />
            <div>
              <h3 className="text-[15px] font-medium text-foreground">Eye-rest score</h3>
              <p className="mt-1 max-w-[30ch] text-[13px] leading-snug text-muted-foreground">
                Breaks rested vs. due today: {dayStats.breaksTaken} of {dayStats.breaksDue} taken, one cut a little short.
              </p>
            </div>
          </article>

          <InsightCards delay={200} className="lg:col-span-12" />
        </div>
      </Reveal>

      <ul className="mt-16 grid grid-cols-1 gap-x-8 gap-y-8 sm:grid-cols-2 lg:grid-cols-4">
        {details.map((item) => (
          <li key={item.title}>
            <span className="grid size-9 place-items-center rounded-[10px] border border-border bg-surface text-foreground shadow-block">
              <Icon icon={item.icon} size={17} />
            </span>
            <h3 className="mt-4 text-[15px] font-medium text-foreground">{item.title}</h3>
            <p className="mt-1.5 text-[14px] leading-relaxed text-muted-foreground">{item.text}</p>
          </li>
        ))}
      </ul>
    </Section>
  );
}

function HeatStat({ label, delay, children }: { label: string; delay: number; children: React.ReactNode }) {
  return (
    <div className="m-fade" style={{ "--d": `${delay}ms` } as React.CSSProperties}>
      <dt className="text-[12px] text-muted-foreground">{label}</dt>
      <dd className="mt-0.5 text-[22px] tracking-[-0.03em] text-foreground">{children}</dd>
    </div>
  );
}
