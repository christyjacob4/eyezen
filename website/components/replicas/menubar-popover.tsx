import {
  ArrowDown01Icon,
  ArrowRight02Icon,
  ChartColumnIcon,
  MoreHorizontalIcon,
  PlayIcon,
  SecurityCheckIcon,
  Settings02Icon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { formatClock } from "@/lib/format";
import { categories, dayStats, formatMinutes, ringGoals, sampleDay, sampleRings, topApps } from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { DotBar, DotClock, DotCountdown, PauseBars } from "./app-dots";
import { AppGlyph, type AppName } from "./app-glyph";
import { RhythmRibbon } from "./rhythm-ribbon";
import { Rings, ringText } from "./rings";

/** What was open in the sample day's top apps. */
const appDetails: Record<string, { glyph: AppName; detail: string }> = {
  Xcode: { glyph: "xcode", detail: "BreakScheduler.swift" },
  Chrome: { glyph: "chrome", detail: "youtube.com · github.com" },
  Figma: { glyph: "figma", detail: "Eyezen 1.0, Menu bar" },
};
const apps = topApps.slice(0, 3);

type MenubarPopoverProps = {
  remaining: number;
  total: number;
  paused: boolean;
  /** "6:14 PM", when the next break comes. */
  breakAt: string;
  onTogglePause: () => void;
  onBreakNow: () => void;
  onSnooze: () => void;
  className?: string;
};

/**
 * The panel under the menu bar item: the timer on a dot display, its block
 * coloured by what it's doing, then the day's rings and top apps. The timer's
 * buttons work.
 */
export function MenubarPopover({ remaining, total, paused, breakAt, onTogglePause, onBreakNow, onSnooze, className }: MenubarPopoverProps) {
  return (
    <div
      className={cn(
        "w-full max-w-[340px] space-y-3.5 rounded-[14px] bg-cream p-3.5 text-ink shadow-[0_0_0_1px_rgb(23_33_28/0.12),0_18px_44px_-18px_rgb(23_33_28/0.55)]",
        className,
      )}
    >
      <div className="flex items-center justify-between">
        <span className="flex h-7 items-baseline gap-1.5 pl-1">
          <span className="app-title text-[20px] leading-7">Eye Care</span>
          <span className="tabular text-[12px] text-ink/84">20m/20s</span>
          <Icon icon={ArrowDown01Icon} size={12} strokeWidth={2.4} className="translate-y-0.5 text-ink/84" />
        </span>
        <div className="flex text-ink/84" aria-hidden>
          {[ChartColumnIcon, Settings02Icon, MoreHorizontalIcon].map((icon, i) => (
            <span key={i} className="grid size-7 place-items-center max-[359px]:w-6">
              <Icon icon={icon} size={16} strokeWidth={1.9} />
            </span>
          ))}
        </div>
      </div>

      <div className={cn("space-y-3 rounded-[10px] p-3.5 transition-colors duration-300", paused ? "bg-sun" : "bg-leaf")}>
        <div className="flex items-center justify-between gap-2 text-[12.5px] whitespace-nowrap">
          <span className="flex items-center gap-1.5 font-medium">
            {paused ? <PauseBars /> : <Icon icon={ViewIcon} size={15} strokeWidth={2} />}
            {paused ? "Paused" : "Focusing"}
          </span>
          <span className="tabular text-ink/84">{paused ? "Timer is on hold" : `Break at ${breakAt}`}</span>
        </div>
        <div>
          <span className="sr-only">{formatClock(remaining)} until the break</span>
          <DotClock text={formatClock(remaining)} />
          <DotCountdown left={remaining / total} className="mt-2" />
        </div>
        <div className="flex gap-[7px]">
          <PanelButton onClick={onTogglePause} icon={paused ? <Icon icon={PlayIcon} size={13} strokeWidth={2.2} /> : <PauseBars />} prominent={paused} className="flex-1">
            {paused ? "Resume" : "Pause"}
          </PanelButton>
          <PanelButton onClick={onBreakNow} prominent={!paused} className="flex-1">
            Break now
          </PanelButton>
          <PanelButton onClick={onSnooze} label="Snooze the break by 5 minutes" className="w-[58px] max-[359px]:w-12">
            +5m
          </PanelButton>
        </div>
      </div>

      <div className="flex items-center gap-[18px] rounded-[10px] bg-ink p-3.5 text-cream max-[359px]:gap-3">
        <Rings rings={sampleRings} size={84} bead={7} className="size-[84px] max-[359px]:size-[64px]" />
        <dl className="flex-1 space-y-1.5 text-[12.5px] whitespace-nowrap max-[359px]:text-[11.5px]">
          <RingRow name="Focus" tone={ringText.focus} value={formatMinutes(dayStats.focus)} goal={formatMinutes(ringGoals.focus)} />
          <RingRow name="Rest" tone={ringText.rest} value={dayStats.breaksTaken} goal={`${ringGoals.rest} breaks`} />
          <RingRow name="Eyes" tone={ringText.eyes} value={dayStats.eyeExercises} goal={`${ringGoals.eyes} exercises`} />
        </dl>
      </div>

      <div>
        <p className="flex items-baseline justify-between">
          <span className="app-title text-[17px]">Top apps today</span>
          <span className="tabular text-[11.5px] text-ink/84">{formatMinutes(dayStats.focus)}</span>
        </p>
        <RhythmRibbon day={sampleDay} from={9 * 60} to={18 * 60} columns={62} rows={2} labels={false} className="mt-1.5" />
        <ul className="mt-3 space-y-2.5">
          {apps.map((item) => {
            const { glyph, detail } = appDetails[item.app];
            return (
              <li key={item.app} className="flex items-start gap-2.5">
                <AppGlyph app={glyph} className="mt-0.5" />
                <div className="min-w-0 flex-1">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="truncate text-[12.5px]">{item.app}</span>
                    <span className="tabular shrink-0 text-[11.5px] text-ink/84">{formatMinutes(item.minutes)}</span>
                  </div>
                  <p className="truncate text-[11px] text-ink/84">{detail}</p>
                  <DotBar fraction={item.minutes / apps[0].minutes} count={44} color={categories[item.category].color} className="mt-1" />
                </div>
              </li>
            );
          })}
        </ul>
      </div>

      <div className="flex items-center justify-between text-[11.5px] font-medium">
        <span className="inline-flex items-center gap-1.5 text-ink/84">
          <Icon icon={SecurityCheckIcon} size={13} strokeWidth={1.9} />
          Smart pause on
        </span>
        <span className="inline-flex items-center gap-1 text-[#0c7f3e]" aria-hidden>
          Dashboard
          <Icon icon={ArrowRight02Icon} size={13} strokeWidth={2.2} />
        </span>
      </div>
    </div>
  );
}

function RingRow({ name, tone, value, goal }: { name: string; tone: string; value: React.ReactNode; goal: string }) {
  return (
    <div className="flex items-baseline justify-between gap-2">
      <dt className={cn("font-semibold", tone)}>{name}</dt>
      <dd className="tabular">
        <span className="font-semibold">{value}</span> <span className="text-cream/84">/ {goal}</span>
      </dd>
    </div>
  );
}

function PanelButton({
  children,
  icon,
  label,
  prominent,
  onClick,
  className,
}: {
  children: React.ReactNode;
  icon?: React.ReactNode;
  label?: string;
  prominent?: boolean;
  onClick: () => void;
  className?: string;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={label}
      className={cn(
        "inline-flex h-[34px] items-center justify-center gap-1.5 rounded-[7px] text-[12.5px] font-medium whitespace-nowrap transition-colors pointer-coarse:h-10",
        prominent ? "bg-ink text-cream hover:bg-[#2c3a33]" : "bg-ink/12 text-ink hover:bg-ink/20",
        className,
      )}
    >
      {icon && <span className="max-[419px]:hidden">{icon}</span>}
      {children}
    </button>
  );
}
