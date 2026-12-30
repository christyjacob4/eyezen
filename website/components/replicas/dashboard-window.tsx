import Image from "next/image";
import {
  ArrowLeft01Icon,
  ArrowRight01Icon,
  Award01Icon,
  ChartColumnIcon,
  EyeIcon,
  GiftIcon,
  GridViewIcon,
  Leaf01Icon,
  Settings02Icon,
  Share08Icon,
  SparklesIcon,
  Sun03Icon,
} from "@hugeicons/core-free-icons";
import { CountUp, DurationCountUp } from "@/components/motion/count-up";
import { Icon } from "@/components/ui/icon";
import {
  type Category,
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
} from "@/lib/sample-data";
import { sampleYear } from "@/lib/sample-prints";
import { cn } from "@/lib/utils";
import medal from "@/public/medal-double-rest.png";
import { DotBar, DotCountdown, PauseBars } from "./app-dots";
import { AppGlyph, type AppName } from "./app-glyph";
import { DayPrintPanel } from "./day-print";
import { InsightCards } from "./insight-cards";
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
  { label: "Today", icon: Sun03Icon, active: true },
  { label: "Activity", icon: ChartColumnIcon },
  { label: "Your Year", icon: GridViewIcon },
  { label: "Breaks", icon: Leaf01Icon },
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
    <div className={cn("flex overflow-hidden rounded-[12px] bg-cream text-ink shadow-[0_0_0_1px_rgb(23_33_28/0.14)]", className)}>
      <Sidebar />

      <div className="min-w-0 flex-1 p-4 sm:p-6 lg:p-7">
        <div className="flex items-center gap-2 md:hidden" aria-hidden>
          <Lights />
        </div>
        <span className="mt-4 inline-flex h-9 items-center gap-1 rounded-full bg-white/70 px-2 ring-1 ring-ink/12 md:mt-0" aria-hidden>
          <Icon icon={ArrowLeft01Icon} size={16} strokeWidth={2} />
          <span className="w-[88px] text-center text-[13px] font-medium">Today</span>
          <Icon icon={ArrowRight01Icon} size={16} strokeWidth={2} className="text-ink/35" />
        </span>

        <p className="app-title mt-5 text-[46px] leading-none sm:text-[52px]">Today</p>
        <p className="mt-2 text-[14px] text-ink/84">{sampleDate.us}. Every ring closed.</p>

        <div className="mt-6 space-y-3">
          <RingsHero />
          <WeekStrip />
          <InsightCards delay={500} />

          <Card title="Your day" note="hour by hour">
            <DayPrintPanel print={samplePrint} />
          </Card>

          <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">
            <Card title="Apps" note={`${topApps.length} used`}>
              <ul className="space-y-3">
                {apps.map((item, i) => (
                  <Usage key={item.app} name={item.app} minutes={item.minutes} most={apps[0].minutes} category={item.category} delay={600 + i * 70}>
                    <AppGlyph app={glyphFor[item.app]} size={24} />
                  </Usage>
                ))}
              </ul>
            </Card>
            <Card title="Sites" note={`${topSites.length} visited`}>
              <ul className="space-y-3">
                {topSites.map((site, i) => (
                  <Usage
                    key={site.domain}
                    name={site.domain}
                    minutes={site.minutes}
                    most={topSites[0].minutes}
                    category={siteCategory[site.domain] ?? "browsing"}
                    delay={650 + i * 70}
                  >
                    <span className="grid size-6 shrink-0 place-items-center rounded-[6px] bg-pale text-[11px] font-medium uppercase">{site.domain[0]}</span>
                  </Usage>
                ))}
              </ul>
            </Card>
          </div>

          <Card title="Claude Code sessions" note={`${formatMinutes(claudeTotal)} active`}>
            <ul className="divide-y divide-ink/17">
              {claudeSessions.map((s) => (
                <li key={s.title} className="flex items-start gap-3 py-2.5 first:pt-0 last:pb-0">
                  <span className="grid size-[26px] shrink-0 place-items-center rounded-[6px] bg-[#d97757]/16 text-[#d97757]">
                    <Icon icon={SparklesIcon} size={14} strokeWidth={2} />
                  </span>
                  <span className="min-w-0 flex-1">
                    <span className="block text-[13px] leading-snug font-medium">{s.title}</span>
                    <span className="mt-0.5 block text-[11.5px] text-ink/84">{s.project}</span>
                  </span>
                  <span className="tabular shrink-0 text-[12.5px] font-medium">{formatMinutes(s.minutes)}</span>
                </li>
              ))}
            </ul>
          </Card>
        </div>
      </div>
    </div>
  );
}

function Lights() {
  return (
    <span className="flex gap-2">
      <span className="size-3 rounded-full bg-[#ff5f57]" />
      <span className="size-3 rounded-full bg-[#febc2e]" />
      <span className="size-3 rounded-full bg-[#28c840]" />
    </span>
  );
}

function Sidebar() {
  return (
    <aside className="hidden w-[210px] shrink-0 bg-ink text-cream md:block" aria-label="Dashboard sections (illustration)">
      {/* As tall as the part of the page you can see at first, like the window it stands for. */}
      <div className="flex h-[620px] flex-col p-3 pt-5">
        <span className="px-2">
          <Lights />
        </span>
        <ul className="mt-6 space-y-0.5">
          {nav.map((item) => (
            <li
              key={item.label}
              className={cn("flex h-8 items-center gap-2.5 rounded-[7px] px-2.5 text-[13px] font-medium", item.active && "bg-[#6bcd86] text-ink")}
            >
              <Icon icon={item.icon} size={17} strokeWidth={1.8} className={item.active ? undefined : "text-leaf"} />
              {item.label}
            </li>
          ))}
        </ul>
        <div className="mt-auto space-y-2">
          <div className="flex items-center gap-2.5 rounded-[7px] bg-cream/8 px-2.5 py-2">
            <Icon icon={GiftIcon} size={16} strokeWidth={1.8} className="text-sun" />
            <p className="text-[12.5px] leading-tight">
              <span className="font-medium">Pro free trial</span>
              <span className="mt-0.5 block text-[11px] text-cream/84">5 days left</span>
            </p>
          </div>
          <p className="flex h-8 items-center gap-2.5 px-2.5 text-[13px]">
            <Icon icon={Settings02Icon} size={16} strokeWidth={1.8} />
            Settings
          </p>
          <div className="rounded-[10px] bg-leaf p-3 text-ink">
            <div className="flex items-start justify-between">
              <div>
                <p className="app-title tabular text-[25px] leading-none">12:34</p>
                <p className="mt-1 text-[11px] text-ink/84">until break</p>
              </div>
              <span className="grid size-[30px] place-items-center rounded-[6px] bg-ink text-cream">
                <PauseBars size={10} />
              </span>
            </div>
            <DotCountdown left={754 / 1200} className="mt-2.5" />
          </div>
        </div>
      </div>
    </aside>
  );
}

/** The day's rings, each ring's number against its goal, then the streak and the next award. */
function RingsHero() {
  return (
    <section className="grid items-center gap-7 rounded-[10px] bg-ink p-5 text-cream sm:grid-cols-[auto_minmax(0,1fr)] sm:p-6 lg:grid-cols-[auto_minmax(0,1fr)_minmax(0,206px)]">
      <Rings rings={sampleRings} size={200} bead={14.5} delay={100} className="mx-auto size-[190px] lg:size-[200px]" />
      <dl className="divide-y divide-cream/17">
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
      <div className="flex flex-wrap items-center gap-x-6 gap-y-4 border-t border-cream/17 pt-5 sm:col-span-2 lg:col-span-1 lg:flex-col lg:items-start lg:border-t-0 lg:border-l lg:pt-0 lg:pl-6">
        <div>
          <p className="app-title text-[38px] leading-none">
            <CountUp value={dayStats.streakDays} suffix=" days" delay={300} duration={900} />
          </p>
          <p className="mt-1.5 text-[12px] leading-snug text-cream/84">in a row with every ring closed</p>
        </div>
        <div className="flex items-center gap-2.5 rounded-[7px] bg-cream/9 py-2 pr-3.5 pl-2.5">
          <Image src={medal} alt="" width={36} height={40} className="h-10 w-9 shrink-0 object-contain" />
          <div className="text-[11.5px] leading-snug">
            <p className="font-semibold">Double Rest</p>
            <p className="text-cream/84">{ringGoals.rest * 2 - dayStats.breaksTaken} breaks to go today</p>
          </div>
        </div>
        <a
          href="#share"
          className="inline-flex h-9 items-center gap-2 rounded-[7px] bg-sky px-4 text-[13.5px] font-medium text-ink transition-colors hover:bg-pale pointer-coarse:h-11"
        >
          <Icon icon={Share08Icon} size={15} strokeWidth={2} />
          Share
        </a>
      </div>
    </section>
  );
}

function Metric({ color, tone, label, goal, children }: { color: string; tone: string; label: string; goal: string; children: React.ReactNode }) {
  return (
    <div className="flex items-center gap-3.5 py-3.5 first:pt-0 last:pb-0">
      <span className="size-[11px] shrink-0 rounded-full" style={{ backgroundColor: color }} />
      <div className="min-w-0 flex-1">
        <dt className="text-[13px] text-cream/84">{label}</dt>
        <dd className="text-[13px] text-cream/84">
          <span className="app-title mr-1.5 text-[31px] leading-none text-cream">{children}</span>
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
    <section className="rounded-[10px] bg-ink p-4 text-cream">
      <Heading title="This week" note={`${closed} of ${sampleWeek.length} days with every ring closed`} />
      <ul className="grid grid-cols-7 gap-1 sm:gap-2">
        {sampleWeek.map((day, i) => (
          <li key={day.date} className={cn("flex flex-col items-center gap-1.5 rounded-[7px] py-2 text-[11px] text-cream/84", i === sampleWeek.length - 1 && "bg-cream/13")}>
            <span className="font-medium">{day.weekday}</span>
            <Rings rings={day.rings} size={56} bead={4.6} delay={350 + i * 60} className="w-[84%] max-w-[56px]" />
            <span className="tabular">{day.date}</span>
          </li>
        ))}
      </ul>
    </section>
  );
}

function Usage({
  name,
  minutes,
  most,
  category,
  delay,
  children,
}: {
  name: string;
  minutes: number;
  most: number;
  category: Category;
  delay: number;
  children: React.ReactNode;
}) {
  return (
    <li className="flex items-center gap-3">
      {children}
      <div className="min-w-0 flex-1">
        <p className="flex items-baseline justify-between gap-3">
          <span className="truncate text-[13px] font-medium">{name}</span>
          <span className="tabular shrink-0 text-[12px] text-ink/84">{formatMinutes(minutes)}</span>
        </p>
        <DotBar fraction={minutes / most} count={40} color={categories[category].color} delay={delay} className="mt-1" />
      </div>
    </li>
  );
}

function Heading({ title, note }: { title: string; note: string }) {
  return (
    <div className="mb-3 flex items-baseline justify-between gap-4">
      <h4 className="app-title shrink-0 text-[18px]">{title}</h4>
      <p className="tabular text-right text-[12px] opacity-84">{note}</p>
    </div>
  );
}

function Card({ title, note, children }: { title: string; note: string; children: React.ReactNode }) {
  return (
    <section className="rounded-[10px] bg-white p-4">
      <Heading title={title} note={note} />
      {children}
    </section>
  );
}
