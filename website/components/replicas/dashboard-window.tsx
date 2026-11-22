import {
  Activity01Icon,
  Calendar03Icon,
  EyeIcon,
  LockIcon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import { CountUp } from "@/components/motion/count-up";
import { Icon } from "@/components/ui/icon";
import {
  blocks,
  categories,
  claudeSessions,
  dayStats,
  formatClock24,
  formatMinutes,
  sampleDate,
  sampleDay,
  topApps,
  topSites,
  type Category,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { AppGlyph, type AppName } from "./app-glyph";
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

const nav = [
  { label: "Today", icon: Calendar03Icon, active: true },
  { label: "Activity", icon: Activity01Icon },
  { label: "Breaks", icon: ViewIcon },
  { label: "Exercises", icon: EyeIcon },
];

/**
 * The Eyezen dashboard window at the end of the sample day. Put it inside a
 * <Reveal> to get the count-ups and the ribbon draw.
 */
export function DashboardWindow({ className }: { className?: string }) {
  const longest = blocks(sampleDay).find((b) => b.end - b.start === dayStats.longest)!;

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

          <dl className="mt-5 grid grid-cols-2 gap-2.5 lg:grid-cols-4">
            <Stat label="Focus time" detail={`Longest ${formatMinutes(dayStats.longest)}`}>
              <CountUp value={dayStats.focus} format="duration" delay={100} />
            </Stat>
            <Stat label="Screen time" detail={`Since ${formatClock24(dayStats.firstActive)}`}>
              <CountUp value={dayStats.screenTime} format="duration" delay={180} />
            </Stat>
            <Stat label="Breaks" detail={`${dayStats.breaksDue - dayStats.breaksTaken} skipped`}>
              <CountUp value={dayStats.breaksTaken} suffix={` of ${dayStats.breaksDue}`} delay={260} duration={1200} />
            </Stat>
            <div className="flex items-center justify-between gap-2 rounded-[12px] border border-border bg-surface p-3.5">
              <div className="min-w-0">
                <dt className="text-[12px] text-muted-foreground">Eye-rest score</dt>
                <dd className="mt-1 text-[20px] tracking-[-0.02em] text-foreground">
                  <CountUp value={dayStats.eyesRested} delay={340} duration={1500} />
                </dd>
                <dd className="mt-0.5 text-[11.5px] text-muted-foreground">Breaks rested vs. due</dd>
              </div>
              <ScoreRing value={dayStats.eyesRested} size={46} stroke={5} delay={340} hideNumber className="max-sm:hidden" />
            </div>
          </dl>

          <section className="mt-2.5 rounded-[12px] border border-border bg-surface p-4">
            <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
              <h4 className="text-[13px] text-foreground">Rhythm</h4>
              <p className="text-[12px] text-muted-foreground">
                Longest stretch {formatClock24(longest.start)}–{formatClock24(longest.end)}
              </p>
            </div>
            <RhythmRibbon day={sampleDay} interactive delay={250} className="mt-4" oddLabelClassName="max-sm:hidden" />
            <CategoryLegend day={sampleDay} className="mt-4" />
          </section>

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

function Stat({ label, detail, children }: { label: string; detail: string; children: React.ReactNode }) {
  return (
    <div className="rounded-[12px] border border-border bg-surface p-3.5">
      <dt className="text-[12px] text-muted-foreground">{label}</dt>
      <dd className="mt-1 text-[20px] tracking-[-0.02em] text-foreground">{children}</dd>
      <dd className="mt-0.5 text-[11.5px] text-muted-foreground">{detail}</dd>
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
