import {
  Activity01Icon,
  ArrowUpRight01Icon,
  Award01Icon,
  Calendar03Icon,
  EyeIcon,
  FireIcon,
  GridViewIcon,
  Leaf01Icon,
  LockIcon,
  Share08Icon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";
import { CountUp, DurationCountUp } from "@/components/motion/count-up";
import { Icon } from "@/components/ui/icon";
import {
  categories,
  claudeSessions,
  dayStats,
  formatMinutes,
  sampleDate,
  sampleDay,
  topApps,
  topSites,
  vsAverage,
  type Category,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { AppGlyph, type AppName } from "./app-glyph";
import {
  AverageCard,
  BreaksTakenCard,
  ClaudeCodeCard,
  DeepWorkCard,
  LongestStreakCard,
  PeakFocusCard,
} from "./insight-cards";
import { CategoryLegend, RhythmRibbon } from "./rhythm-ribbon";
import { ScoreRing } from "./score-ring";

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
 * The Today page of the Eyezen window at the end of the sample day: the hero
 * card with the rhythm ribbon, six insight cards, then apps, sites and Claude
 * Code sessions. Put it inside a <Reveal> to get the count-ups and the draw.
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
              <p className="text-[13px] text-muted-foreground">{sampleDate.us}</p>
            </div>
            <div className="flex rounded-[8px] border border-border bg-surface-2 p-0.5 text-[12px] text-muted-foreground" aria-hidden>
              <span className="px-2 py-1">‹</span>
              <span className="rounded-[6px] bg-surface px-2.5 py-1 text-foreground shadow-block ring-1 ring-border">Today</span>
              <span className="px-2 py-1">›</span>
            </div>
          </div>

          <section className="mt-5 rounded-[14px] border border-border bg-surface p-4 sm:p-5">
            <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-5">
              <div>
                <p className="text-[12px] text-muted-foreground">Focused today</p>
                <p className="mt-1 text-[44px] leading-none tracking-[-0.045em] text-foreground">
                  <DurationCountUp
                    value={dayStats.focus}
                    delay={100}
                    unitClassName="text-[26px] tracking-[-0.02em] text-muted-foreground"
                  />
                </p>
                <div className="mt-3 flex flex-wrap items-center gap-x-2.5 gap-y-1.5 text-[12.5px] text-muted-foreground">
                  <span className="tabular inline-flex items-center gap-1 rounded-full bg-primary-soft px-2 py-0.5 text-primary-ink">
                    <Icon icon={ArrowUpRight01Icon} size={12} strokeWidth={2} />+{vsAverage}% vs. avg
                  </span>
                  <span className="tabular">{formatMinutes(dayStats.screenTime)} on screen</span>
                </div>
              </div>

              <div className="flex flex-wrap items-center gap-x-5 gap-y-4">
                <HeroStat icon={Leaf01Icon} color="#14B8A6" label={dayStats.breaksTaken >= dayStats.breakGoal ? "breaks, goal met" : "breaks"}>
                  <CountUp value={dayStats.breaksTaken} delay={220} duration={1200} />
                </HeroStat>
                <HeroStat icon={FireIcon} color="#F97316" label="day streak">
                  <CountUp value={dayStats.streakDays} delay={300} duration={900} />
                </HeroStat>
                <ScoreRing
                  value={dayStats.eyesRested}
                  size={68}
                  stroke={6}
                  delay={380}
                  caption="eye score"
                  numberClassName="text-[19px] tracking-[-0.03em]"
                  captionClassName="mt-0.5 text-[9.5px] leading-none"
                />
                <a
                  href="#share"
                  className="inline-flex h-9 items-center gap-1.5 rounded-[10px] bg-primary-ink px-3.5 text-[13px] text-primary-foreground shadow-[inset_0_1px_0_rgb(255_255_255/0.18)] transition-colors hover:bg-[#166534] dark:hover:bg-[#86efac]"
                >
                  <Icon icon={Share08Icon} size={15} />
                  Share
                </a>
              </div>
            </div>

            <RhythmRibbon day={sampleDay} interactive delay={300} className="mt-6" oddLabelClassName="max-sm:hidden" />
            <div className="mt-4 flex flex-wrap items-center justify-between gap-x-4 gap-y-2">
              <CategoryLegend day={sampleDay} showBreaks={false} />
              <span className="inline-flex items-center gap-1.5 text-[12px] text-muted-foreground">
                <span className="h-2.5 w-[3px] rounded-full bg-rest shadow-[0_0_0_1px_var(--rest-edge)]" />
                {dayStats.breaksTaken} breaks
              </span>
            </div>
          </section>

          <div className="mt-2.5 grid grid-cols-1 gap-2.5 sm:grid-cols-2 lg:grid-cols-3">
            <PeakFocusCard size="sm" delay={600} />
            <LongestStreakCard size="sm" delay={680} />
            <DeepWorkCard size="sm" delay={760} />
            <BreaksTakenCard size="sm" delay={840} />
            <AverageCard size="sm" delay={920} />
            <ClaudeCodeCard size="sm" delay={1000} />
          </div>

          <div className="mt-2.5 grid grid-cols-1 gap-2.5 lg:grid-cols-2">
            <Panel title="Top apps">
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
            <Panel title="Top sites">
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

          <Panel title="Claude Code sessions" className="mt-2.5">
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

function HeroStat({
  icon,
  color,
  label,
  children,
}: {
  icon: IconSvgElement;
  color: string;
  label: string;
  children: React.ReactNode;
}) {
  return (
    <div className="flex items-center gap-2">
      <span className="grid size-8 shrink-0 place-items-center rounded-full" style={{ color, backgroundColor: `${color}1f` }}>
        <Icon icon={icon} size={16} strokeWidth={1.8} />
      </span>
      <div className="leading-tight">
        <p className="text-[18px] tracking-[-0.02em] text-foreground">{children}</p>
        <p className="text-[11.5px] text-muted-foreground">{label}</p>
      </div>
    </div>
  );
}

function Panel({ title, className, children }: { title: string; className?: string; children: React.ReactNode }) {
  return (
    <section className={cn("rounded-[12px] border border-border bg-surface p-4", className)}>
      <h4 className="mb-3.5 text-[13px] text-foreground">{title}</h4>
      {children}
    </section>
  );
}
