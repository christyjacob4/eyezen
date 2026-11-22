import {
  DashboardSquare02Icon,
  PauseIcon,
  PlayIcon,
  PlusSignIcon,
  Settings02Icon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { formatClock } from "@/lib/format";
import { cn } from "@/lib/utils";
import { AppGlyph, type AppName } from "./app-glyph";
import { ProgressRing } from "./progress-ring";

type TopApp = { app: AppName; name: string; detail?: string; duration: string; share: number };

// The same sample Sunday as the Focus Card and the dashboard.
const topApps: TopApp[] = [
  { app: "xcode", name: "Xcode", duration: "1h 56m", share: 1 },
  { app: "chrome", name: "Chrome", detail: "youtube.com · github.com", duration: "1h 8m", share: 68 / 116 },
  { app: "ghostty", name: "Ghostty — Claude Code", duration: "30m", share: 30 / 116 },
];

const stats = [
  { label: "Focus", value: "5h 12m" },
  { label: "Breaks", value: "14/15" },
  { label: "Streak", value: "6d" },
];

type MenubarPopoverProps = {
  remaining: number;
  total: number;
  paused: boolean;
  onTogglePause?: () => void;
  onBreakNow?: () => void;
  onSnooze?: () => void;
  className?: string;
};

export function MenubarPopover({
  remaining,
  total,
  paused,
  onTogglePause,
  onBreakNow,
  onSnooze,
  className,
}: MenubarPopoverProps) {
  return (
    <div className={cn("glass w-full max-w-[340px] rounded-[18px] p-3.5 text-foreground", className)}>
      <div className="flex items-center justify-between">
        <span className="inline-flex items-center gap-1.5 rounded-full bg-[var(--glass-button)] py-1 pr-2.5 pl-2 text-[12px] text-foreground">
          <span className="size-1.5 rounded-full bg-primary" />
          Eye Care · 20m/20s
        </span>
        <div className="flex gap-1">
          <GlassIconButton label="Open dashboard" icon={DashboardSquare02Icon} />
          <GlassIconButton label="Open settings" icon={Settings02Icon} />
        </div>
      </div>

      <div className="flex justify-center pt-4 pb-3.5">
        <ProgressRing progress={remaining / total} size={168} stroke={7} barClassName={paused ? "stroke-faint-foreground" : "stroke-primary"}>
          <p className="tabular font-mono text-[34px] leading-none tracking-[-0.04em] text-foreground">
            {formatClock(remaining)}
          </p>
          <p className="mt-2 text-[11.5px] text-muted-foreground">
            {paused ? "paused" : "until your next break"}
          </p>
        </ProgressRing>
      </div>

      <div className="grid grid-cols-3 gap-1.5">
        <GlassButton onClick={onTogglePause} icon={paused ? PlayIcon : PauseIcon} pressed={paused}>
          {paused ? "Resume" : "Pause"}
        </GlassButton>
        <GlassButton onClick={onBreakNow} icon={ViewIcon}>
          Break now
        </GlassButton>
        <GlassButton onClick={onSnooze} icon={PlusSignIcon}>
          5 min
        </GlassButton>
      </div>

      <dl className="mt-3 grid grid-cols-3 gap-1.5">
        {stats.map((stat) => (
          <div key={stat.label} className="rounded-[10px] bg-[var(--glass-button)] px-2.5 py-2">
            <dt className="text-[11px] text-muted-foreground">{stat.label}</dt>
            <dd className="tabular mt-0.5 text-[14px] text-foreground">{stat.value}</dd>
          </div>
        ))}
      </dl>

      <div className="mt-3.5">
        <p className="px-0.5 text-[11.5px] text-muted-foreground">Top apps today</p>
        <ul className="mt-2 space-y-2.5">
          {topApps.map((item) => (
            <li key={item.name} className="flex items-start gap-2.5">
              <AppGlyph app={item.app} className="mt-0.5" />
              <div className="min-w-0 flex-1">
                <div className="flex items-baseline justify-between gap-2">
                  <span className="truncate text-[12.5px] text-foreground">{item.name}</span>
                  <span className="tabular shrink-0 font-mono text-[11.5px] text-muted-foreground">{item.duration}</span>
                </div>
                {item.detail ? <p className="truncate text-[11px] text-muted-foreground">{item.detail}</p> : null}
                <div className="mt-1.5 h-[3px] rounded-full bg-[var(--glass-button)]">
                  <div className="h-full rounded-full bg-primary/80" style={{ width: `${item.share * 100}%` }} />
                </div>
              </div>
            </li>
          ))}
        </ul>
      </div>

      <div className="mt-3.5 flex items-center justify-between border-t border-[var(--glass-edge)] pt-2.5 text-[11.5px] text-muted-foreground">
        <span className="inline-flex items-center gap-1.5">
          <span className="relative flex size-1.5">
            <span className="absolute inline-flex size-full animate-ping rounded-full bg-primary/60 [animation-duration:2.4s]" />
            <span className="relative inline-flex size-1.5 rounded-full bg-primary" />
          </span>
          Smart pause on
        </span>
        <span>Eyezen 2.0</span>
      </div>
    </div>
  );
}

function GlassIconButton({ label, icon }: { label: string; icon: typeof ViewIcon }) {
  return (
    <span
      role="img"
      aria-label={label}
      className="grid size-7 place-items-center rounded-full bg-[var(--glass-button)] text-muted-foreground"
    >
      <Icon icon={icon} size={14} />
    </span>
  );
}

function GlassButton({
  children,
  icon,
  onClick,
  pressed,
}: {
  children: React.ReactNode;
  icon: typeof ViewIcon;
  onClick?: () => void;
  pressed?: boolean;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-pressed={pressed}
      disabled={!onClick}
      className="inline-flex h-9 items-center justify-center gap-1.5 rounded-[10px] bg-[var(--glass-button)] text-[12px] text-foreground ring-1 ring-[var(--glass-edge)] transition-colors ring-inset hover:bg-foreground/[0.09] focus-visible:outline-2 focus-visible:outline-ring disabled:cursor-default disabled:hover:bg-[var(--glass-button)]"
    >
      <Icon icon={icon} size={14} />
      {children}
    </button>
  );
}
