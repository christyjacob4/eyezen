import Image from "next/image";
import {
  Activity01Icon,
  Award01Icon,
  Calendar03Icon,
  EyeIcon,
  GridViewIcon,
  LockIcon,
  Share08Icon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import { CountUp, DurationCountUp } from "@/components/motion/count-up";
import { Icon } from "@/components/ui/icon";
import {
  categories,
  claudeSessions,
  claudeTotal,
  dayStats,
  formatMinutes,
  ringGoals,
  sampleDate,
  sampleRings,
  sampleWeek,
  topApps,
  topSites,
  type Category,
} from "@/lib/sample-data";
import { sampleYear } from "@/lib/sample-prints";
import { cn } from "@/lib/utils";
import medal from "@/public/medal-double-rest.png";
import { AppGlyph, type AppName } from "./app-glyph";
import { DayPrintPanel } from "./day-print";
import {
  AverageCard,
  BreaksTakenCard,
  ClaudeCodeCard,
  DeepWorkCard,
  LongestFocusCard,
  PeakFocusCard,
} from "./insight-cards";
import { Rings, ringColors, ringText } from "./rings";

const samplePrint = sampleYear.days[sampleYear.sample].print!;

const glyphFor: Record<string, AppName> = {
  Xcode: "xcode",
  Chrome: "chrome",
  Figma: "figma",
  Ghostty: "ghostty",
  Notion: "notion",
};

const apps = topApps.filter((a) => a.app in glyphFor).slice(0, 5);
const siteCategory: Record<string, Category> = { "youtube.com": "entertainment" };

// The app's sidebar, in its order.
const nav = [
  { label: "Today", icon: Calendar03Icon, active: true },
  { label: "Activity", icon: Activity01Icon },
  { label: "Your Year", icon: GridViewIcon },
  { label: "Breaks", icon: ViewIcon },
  { label: "Awards", icon: Award01Icon },
  { label: "Exercises", icon: EyeIcon },
];

/**
 * The Today page of the Eyezen window at the end of the sample day: the rings,
 * the week, six insight cards and the day's print, then apps, sites and Claude
 * Code sessions. Put it inside a <Reveal> to get the count-ups and the rings.
 */
export function DashboardWindow({ className }: { className?: string }) {
  return (
    <div className={cn("overflow-hidden rounded-[20px] border border-border bg-surface shadow-float", className)}>
      <div className="flex h-11 items-center border-b border-border bg-surface-2/60 px-4">
        <div className="flex gap-2" aria-hidden>
          <span className="size-3 rounded-full bg-[#ff5f57]" />
          <span className="size-3 rounded-full bg-[#febc2e]" />
          <span className="size-3 rounded-full bg-[#28c840]" />
        </div>
        <p className="flex-1 pr-12 text-center text-[13px] text-muted-foreground">Eyezen</p>
      </div>

      <div className="flex">
        <aside className="hidden w-[200px] shrink-0 flex-col border-r border-border bg-surface-2/40 p-3 md:flex" aria-label="Dashboard sections (illustration)">
          <ul className="space-y-0.5">
            {nav.map((item) => (
              <li
                key={item.label}
                className={cn(
                  "flex items-center gap-2.5 rounded-[8px] px-2.5 py-1.5 text-[13px]",
                  item.active ? "bg-surface text-foreground shadow-block ring-1 ring-border" : "text-muted-foreground",
                )}
              >
                <Icon icon={item.icon} size={15} />
                {item.label}
              </li>
            ))}
          </ul>
          <p className="mt-auto flex items-center gap-2 px-2.5 pt-6 text-[12px] text-muted-foreground">
            <Icon icon={LockIcon} size={13} />
            Stored on this Mac
          </p>
        </aside>

        <div className="min-w-0 flex-1 p-4 sm:p-6">
          <div className="flex flex-wrap items-end justify-between gap-3">
            <div>
              <p className="text-[20px] tracking-[-0.02em] text-foreground">Today</p>
              <p className="text-[13px] text-muted-foreground">{sampleDate.us}. Every ring closed.</p>
            </div>
            <div className="flex rounded-[8px] border border-border bg-surface-2 p-0.5 text-[12px] text-muted-foreground" aria-hidden>
              <span className="px-2 py-1">‹</span>
              <span className="rounded-[6px] bg-surface px-2.5 py-1 text-foreground shadow-block ring-1 ring-border">Today</span>
              <span className="px-2 py-1">›</span>
            </div>
          </div>

          <RingsHero />
          <WeekStrip />

          <div className="mt-2.5 grid grid-cols-1 gap-2.5 sm:grid-cols-2 lg:grid-cols-3">
            <PeakFocusCard size="sm" delay={600} />
            <LongestFocusCard size="sm" delay={680} />
            <DeepWorkCard size="sm" delay={760} />
            <BreaksTakenCard size="sm" delay={840} />
            <AverageCard size="sm" delay={920} />
            <ClaudeCodeCard size="sm" delay={1000} />
          </div>

          <Panel title="Your day" note="hour by hour" className="mt-2.5">
            <DayPrintPanel print={samplePrint} />
          </Panel>

          <div className="mt-2.5 grid grid-cols-1 gap-2.5 lg:grid-cols-2">
            <Panel title="Apps" note={`${topApps.length} used`}>
              <ul className="space-y-2.5">
                {apps.map((item, i) => (
                  <li key={item.app} className="flex items-center gap-3">
                    <AppGlyph app={glyphFor[item.app]} size={20} />
                    <span className="w-16 shrink-0 truncate text-[13px] text-foreground">{item.app}</span>
                    <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-2">
                      <span
                        className="m-grow-x block h-full rounded-full"
                        style={
                          {
                            width: `${(item.minutes / apps[0].minutes) * 100}%`,
                            backgroundColor: categories[item.category].color,
                            "--d": `${600 + i * 70}ms`,
                          } as React.CSSProperties
                        }
                      />
                    </span>
                    <span className="tabular w-12 shrink-0 text-right font-mono text-[12px] text-muted-foreground">
                      {formatMinutes(item.minutes)}
                    </span>
                  </li>
                ))}
              </ul>
            </Panel>
            <Panel title="Sites" note={`${topSites.length} visited`}>
              <ul className="space-y-2.5">
                {topSites.map((site, i) => (
                  <li key={site.domain} className="flex items-center gap-3">
                    <span className="grid size-5 shrink-0 place-items-center rounded-[5px] bg-surface-2 text-[10px] text-muted-foreground uppercase">
                      {site.domain[0]}
                    </span>
                    <span className="min-w-0 flex-1 truncate text-[13px] text-foreground">{site.domain}</span>
                    <span className="h-1.5 w-16 shrink-0 overflow-hidden rounded-full bg-surface-2 sm:w-24">
                      <span
                        className="m-grow-x block h-full rounded-full"
                        style={
                          {
                            width: `${(site.minutes / topSites[0].minutes) * 100}%`,
                            backgroundColor: categories[siteCategory[site.domain] ?? "browsing"].color,
                            "--d": `${650 + i * 70}ms`,
                          } as React.CSSProperties
                        }
                      />
                    </span>
                    <span className="tabular w-10 shrink-0 text-right font-mono text-[12px] text-muted-foreground">
                      {formatMinutes(site.minutes)}
                    </span>
                  </li>
                ))}
              </ul>
            </Panel>
          </div>

          <Panel title="Claude Code sessions" note={`${formatMinutes(claudeTotal)} active`} className="mt-2.5">
            <ul className="divide-y divide-border">
              {claudeSessions.map((s) => (
                <li
                  key={s.title}
                  className="grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-x-3 gap-y-1 py-2.5 first:pt-0 last:pb-0"
                >
                  <span className="col-start-1 row-start-1 justify-self-start rounded-[6px] bg-surface-2 px-2 py-0.5 font-mono text-[11.5px] text-foreground">
                    {s.project}
                  </span>
                  <span className="col-span-3 row-start-2 text-[13px] text-muted-foreground sm:col-span-1 sm:col-start-2 sm:row-start-1 sm:truncate">
                    {s.title}
                  </span>
                  <span className="tabular col-start-3 row-start-1 justify-self-end font-mono text-[12px] text-muted-foreground">
                    {formatMinutes(s.minutes)}
                  </span>
                </li>
              ))}
            </ul>
          </Panel>
        </div>
      </div>
    </div>
  );
}

/** The day's rings, each ring's number against its goal, then the streak and the next award. */
function RingsHero() {
  return (
    <section className="mt-5 grid items-center gap-6 rounded-[14px] border border-border bg-surface p-4 sm:grid-cols-[auto_minmax(0,1fr)] sm:p-6 lg:grid-cols-[auto_minmax(0,1fr)_minmax(0,184px)]">
      <Rings rings={sampleRings} size={196} stroke={17} delay={100} className="mx-auto size-[168px] lg:size-[184px]" />
      <dl className="divide-y divide-border">
        <Metric color={ringColors.focus} tone={ringText.focus} label="Focus" goal={`of ${formatMinutes(ringGoals.focus)}`}>
          <DurationCountUp value={dayStats.focus} delay={150} />
        </Metric>
        <Metric color={ringColors.rest} tone={ringText.rest} label="Rest" goal={`of ${ringGoals.rest} breaks`}>
          <CountUp value={dayStats.breaksTaken} delay={260} duration={1200} />
        </Metric>
        <Metric color={ringColors.eyes} tone={ringText.eyes} label="Eyes" goal={`of ${ringGoals.eyes} exercises`}>
          <CountUp value={dayStats.eyeExercises} delay={370} duration={900} />
        </Metric>
      </dl>
      <div className="flex flex-wrap items-center gap-x-6 gap-y-4 border-t border-border pt-5 sm:col-span-2 lg:col-span-1 lg:flex-col lg:items-start lg:border-t-0 lg:border-l lg:pt-0 lg:pl-6">
        <div>
          <p className="text-[28px] leading-none font-medium tracking-[-0.03em] text-foreground">
            <CountUp value={dayStats.streakDays} suffix=" days" delay={300} duration={900} />
          </p>
          <p className="mt-1.5 text-[12px] leading-snug text-muted-foreground">in a row with every ring closed</p>
        </div>
        <div className="flex items-center gap-2.5 rounded-[12px] bg-surface-2 py-2 pr-3.5 pl-2.5">
          <Image src={medal} alt="" width={36} height={36} className="size-9 shrink-0" />
          <div className="text-[11.5px] leading-snug">
            <p className="font-medium text-foreground">Double Rest</p>
            <p className="text-muted-foreground">{ringGoals.rest * 2 - dayStats.breaksTaken} breaks to go today</p>
          </div>
        </div>
        <a
          href="#share"
          className="inline-flex h-9 items-center gap-1.5 rounded-[10px] bg-primary-ink px-3.5 text-[13px] text-primary-foreground shadow-[inset_0_1px_0_rgb(255_255_255/0.18)] transition-colors hover:bg-[#166534] pointer-coarse:h-11 dark:hover:bg-[#86efac]"
        >
          <Icon icon={Share08Icon} size={15} />
          Share
        </a>
      </div>
    </section>
  );
}

function Metric({
  color,
  tone,
  label,
  goal,
  children,
}: {
  color: string;
  tone: string;
  label: string;
  goal: string;
  children: React.ReactNode;
}) {
  return (
    <div className="flex items-center gap-3.5 py-3.5 first:pt-0 last:pb-0">
      <span className="size-2.5 shrink-0 rounded-full" style={{ backgroundColor: color }} />
      <div className="min-w-0 flex-1">
        <dt className="text-[12px] text-muted-foreground">{label}</dt>
        <dd className="mt-0.5 text-[13px] text-muted-foreground">
          <span className="mr-1.5 text-[23px] leading-none font-medium tracking-[-0.03em] text-foreground">{children}</span>
          {goal}
        </dd>
      </div>
      <span className={cn("text-[12.5px] font-medium", tone)}>Closed</span>
    </div>
  );
}

/** A small set of rings for each day of the week, the sample Sunday picked. */
function WeekStrip() {
  const closed = sampleWeek.filter((d) => d.rings.focus >= 1 && d.rings.rest >= 1 && d.rings.eyes >= 1).length;
  return (
    <Panel title="This week" note={`${closed} of ${sampleWeek.length} days with every ring closed`} className="mt-2.5">
      <ul className="grid grid-cols-7 gap-1 sm:gap-2">
        {sampleWeek.map((day, i) => (
          <li
            key={day.date}
            className={cn(
              "flex flex-col items-center gap-1.5 rounded-[12px] border border-transparent py-2 text-[11px] text-muted-foreground",
              i === sampleWeek.length - 1 && "border-primary/45 bg-primary/[0.08]",
            )}
          >
            {day.weekday}
            <Rings rings={day.rings} size={50} stroke={5.5} delay={350 + i * 60} className="w-[78%] max-w-[46px]" />
            <span className="tabular">{day.date}</span>
          </li>
        ))}
      </ul>
    </Panel>
  );
}

function Panel({ title, note, className, children }: { title: string; note?: string; className?: string; children: React.ReactNode }) {
  return (
    <section className={cn("rounded-[12px] border border-border bg-surface p-4", className)}>
      <div className="mb-3.5 flex items-baseline justify-between gap-4">
        <h4 className="shrink-0 text-[13px] font-medium text-foreground">{title}</h4>
        {note && <p className="tabular text-right text-[12px] text-muted-foreground">{note}</p>}
      </div>
      {children}
    </section>
  );
}
