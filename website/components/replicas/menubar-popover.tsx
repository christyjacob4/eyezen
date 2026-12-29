import {
  ArrowDown01Icon,
  ArrowRight01Icon,
  ChartColumnIcon,
  Leaf01Icon,
  MoreHorizontalIcon,
  PauseIcon,
  PlayIcon,
  SecurityCheckIcon,
  Settings02Icon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";
import { Icon } from "@/components/ui/icon";
import { formatClock } from "@/lib/format";
import { categories, dayStats, formatMinutes, ringGoals, sampleDay, sampleRings, topApps } from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { AppGlyph, type AppName } from "./app-glyph";
import { ProgressRing } from "./progress-ring";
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
 * The panel under the menu bar item: the timer on a card tinted by what it's
 * doing, then the day's rings and top apps. The timer's buttons work.
 */
export function MenubarPopover({ remaining, total, paused, breakAt, onTogglePause, onBreakNow, onSnooze, className }: MenubarPopoverProps) {
  return (
    <div className={cn("glass w-full max-w-[340px] rounded-[20px] p-4 text-foreground", className)}>
      <div className="flex items-center justify-between">
        <span className="inline-flex h-7 items-center gap-1.5 rounded-full bg-[var(--glass-button)] px-2.5 text-[12px] font-medium whitespace-nowrap text-foreground ring-1 ring-[var(--glass-edge)] ring-inset">
          <Icon icon={ViewIcon} size={14} strokeWidth={2} className="text-primary-ink" />
          Eye Care · 20m/20s
          <Icon icon={ArrowDown01Icon} size={12} strokeWidth={2} className="text-muted-foreground" />
        </span>
        <div className="flex text-muted-foreground" aria-hidden>
          {[ChartColumnIcon, Settings02Icon, MoreHorizontalIcon].map((icon, i) => (
            <span key={i} className="grid size-7 place-items-center max-[359px]:w-6">
              <Icon icon={icon} size={16} />
            </span>
          ))}
        </div>
      </div>

      <div
        className={cn(
          "mt-3.5 rounded-[16px] border p-3.5 transition-colors duration-300",
          paused ? "border-[#f59e0b]/25 bg-[#f59e0b]/10" : "border-primary/20 bg-primary/10",
        )}
      >
        <div className="flex items-center gap-3.5 max-[359px]:gap-2.5">
          <ProgressRing progress={remaining / total} size={72} stroke={6} barClassName={paused ? "stroke-[#f59e0b]" : "stroke-primary"}>
            <p className="tabular text-[17px] font-medium tracking-[-0.02em]">{formatClock(remaining)}</p>
          </ProgressRing>
          <div className="min-w-0">
            <p className={cn("flex items-center gap-1.5 text-[12px] font-medium", paused ? "text-[#92400e] dark:text-[#fbbf24]" : "text-primary-ink")}>
              <Icon icon={paused ? PauseIcon : ViewIcon} size={14} strokeWidth={2} />
              {paused ? "Paused" : "Focusing"}
            </p>
            <p className="tabular mt-1 text-[15px] font-medium tracking-[-0.01em] whitespace-nowrap max-[359px]:text-[14px]">{paused ? "Timer is on hold" : `Break at ${breakAt}`}</p>
          </div>
        </div>
        <div className="mt-3.5 flex gap-2">
          <PanelButton onClick={onTogglePause} icon={paused ? PlayIcon : PauseIcon} className="flex-1">
            {paused ? "Resume" : "Pause"}
          </PanelButton>
          <PanelButton onClick={onBreakNow} icon={Leaf01Icon} prominent className="flex-1">
            Break now
          </PanelButton>
          <PanelButton onClick={onSnooze} label="Snooze the break by 5 minutes" className="w-16 max-[359px]:w-12">
            +5m
          </PanelButton>
        </div>
      </div>

      <div className="mt-3.5 flex items-center gap-4 rounded-[16px] max-[359px]:gap-3 border border-[var(--glass-edge)] bg-[var(--glass-button)] p-3.5">
        <Rings rings={sampleRings} size={84} stroke={9} className="size-[84px] max-[359px]:size-[64px]" />
        <dl className="flex-1 space-y-1.5 text-[12.5px] whitespace-nowrap max-[359px]:text-[11.5px]">
          <RingRow name="Focus" tone={ringText.focus} value={formatMinutes(dayStats.focus)} goal={formatMinutes(ringGoals.focus)} />
          <RingRow name="Rest" tone={ringText.rest} value={dayStats.breaksTaken} goal={`${ringGoals.rest} breaks`} />
          <RingRow name="Eyes" tone={ringText.eyes} value={dayStats.eyeExercises} goal={`${ringGoals.eyes} exercises`} />
        </dl>
      </div>

      <div className="mt-3.5">
        <p className="flex items-baseline justify-between text-[12px]">
          <span className="font-medium">Top apps today</span>
          <span className="tabular text-[11.5px] text-muted-foreground">{formatMinutes(dayStats.focus)}</span>
        </p>
        <RhythmRibbon
          day={sampleDay}
          from={9 * 60}
          to={18 * 60}
          labels={false}
          className="mt-1.5"
          style={{ "--ribbon-h": "10px", "--ribbon-r": "3px", "--seg-r": "1px", "--tick-h": "5px", "--tick-gap": "3px" } as React.CSSProperties}
        />
        <ul className="mt-3 space-y-2.5">
          {apps.map((item) => {
            const { glyph, detail } = appDetails[item.app];
            return (
              <li key={item.app} className="flex items-start gap-2.5">
                <AppGlyph app={glyph} className="mt-0.5" />
                <div className="min-w-0 flex-1">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="truncate text-[12.5px]">{item.app}</span>
                    <span className="tabular shrink-0 text-[11.5px] text-muted-foreground">{formatMinutes(item.minutes)}</span>
                  </div>
                  <p className="truncate text-[11px] text-muted-foreground">{detail}</p>
                  <div className="mt-1 h-[3px] rounded-full bg-[var(--glass-button)]">
                    <div
                      className="h-full rounded-full"
                      style={{ width: `${(item.minutes / apps[0].minutes) * 100}%`, backgroundColor: categories[item.category].color }}
                    />
                  </div>
                </div>
              </li>
            );
          })}
        </ul>
      </div>

      <div className="mt-3.5 flex items-center justify-between text-[11.5px] font-medium">
        <span className="inline-flex items-center gap-1.5 text-muted-foreground">
          <Icon icon={SecurityCheckIcon} size={13} strokeWidth={1.8} />
          Smart pause on
        </span>
        <span className="inline-flex items-center gap-0.5 text-primary-ink" aria-hidden>
          Dashboard
          <Icon icon={ArrowRight01Icon} size={13} strokeWidth={2} />
        </span>
      </div>
    </div>
  );
}

function RingRow({ name, tone, value, goal }: { name: string; tone: string; value: React.ReactNode; goal: string }) {
  return (
    <div className="flex items-baseline justify-between gap-2">
      <dt className={cn("font-medium", tone)}>{name}</dt>
      <dd className="tabular">
        <span className="font-medium">{value}</span> <span className="text-muted-foreground">/ {goal}</span>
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
  icon?: IconSvgElement;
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
        "inline-flex h-8 items-center justify-center gap-1.5 rounded-full text-[12px] font-medium whitespace-nowrap transition-colors pointer-coarse:h-10",
        prominent
          ? "bg-primary-ink text-primary-foreground hover:bg-[#166534] dark:hover:bg-[#86efac]"
          : "bg-[var(--glass-button)] text-foreground ring-1 ring-[var(--glass-edge)] ring-inset hover:bg-foreground/[0.09]",
        className,
      )}
    >
      {icon && <Icon icon={icon} size={14} strokeWidth={1.8} className="max-[359px]:hidden" />}
      {children}
    </button>
  );
}
