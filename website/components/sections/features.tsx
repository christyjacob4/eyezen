import { CommandIcon, CpuIcon, FlashIcon, SparklesIcon } from "@hugeicons/core-free-icons";
import { BreakSettings } from "@/components/replicas/break-settings";
import { ModeRhythm } from "@/components/replicas/mode-rhythm";
import { Icon } from "@/components/ui/icon";
import { LogoMark } from "@/components/ui/logo";
import { Block, Section, SectionHeader } from "@/components/ui/section";
import { cn } from "@/lib/utils";

export function Features() {
  return (
    <Section id="features" labelledBy="features-title">
      <SectionHeader
        id="features-title"
        title="Breaks that fit the way you work"
        description="Pick a rhythm, get a heads-up before each break, and let Eyezen cover every display when it's time to look away. Then it gets out of the way."
      />

      <div className="mt-14 grid grid-cols-1 gap-3 md:grid-cols-6">
        <FeatureBlock
          className="md:col-span-4"
          title="Four rhythms, one click"
          description="Eye Care follows the 20-20-20 rule. Pomodoro and Deep Work suit longer stretches. Custom takes any numbers you like."
        >
          <ModeRhythm />
        </FeatureBlock>

        <FeatureBlock
          className="md:col-span-2"
          title="A heads-up first"
          description="A notification gives you a moment to wrap up, with actions to start the break or snooze it."
        >
          <NotificationReplica />
        </FeatureBlock>

        <FeatureBlock
          className="md:col-span-2"
          title="Snooze, within limits"
          description="Push a break back when you must, up to a limit per cycle. Strict mode removes Skip entirely."
        >
          <BreakSettings />
        </FeatureBlock>

        <FeatureBlock
          className="md:col-span-2"
          title="Every display, every time"
          description="The break overlay covers all of your screens, so there is no second monitor to keep typing on."
        >
          <DisplaysReplica />
        </FeatureBlock>

        <FeatureBlock
          className="md:col-span-2"
          title="Keyboard and Shortcuts"
          description="System-wide ⌃⌥⌘ shortcuts that stay out of your apps' way, plus Shortcuts app actions to start, pause or skip from your own automations."
        >
          <ShortcutsReplica />
        </FeatureBlock>

        <Block className="p-6 md:col-span-6 md:p-7">
          <div className="grid grid-cols-1 gap-6 md:grid-cols-[minmax(0,1fr)_minmax(0,2fr)] md:items-center md:gap-10">
            <div>
              <h3 className="text-[15px] font-medium text-foreground">Native, light and quiet</h3>
              <p className="mt-1.5 max-w-[40ch] text-[14px] leading-relaxed text-muted-foreground">
                Built in SwiftUI for macOS 26, so it looks and behaves like the rest of your Mac.
              </p>
            </div>
            <ul className="grid grid-cols-1 gap-px overflow-hidden rounded-[12px] border border-border bg-border sm:grid-cols-3">
              {[
                { icon: SparklesIcon, title: "Liquid Glass", text: "Designed for macOS 26 Tahoe" },
                { icon: FlashIcon, title: "Swift 6", text: "Native SwiftUI, no web views" },
                { icon: CpuIcon, title: "Event-driven", text: "Very low CPU, all day long" },
              ].map((item) => (
                <li key={item.title} className="flex items-start gap-3 bg-surface p-4">
                  <span className="grid size-8 shrink-0 place-items-center rounded-[8px] bg-surface-2 text-foreground">
                    <Icon icon={item.icon} size={16} />
                  </span>
                  <div>
                    <p className="text-[13.5px] text-foreground">{item.title}</p>
                    <p className="text-[12.5px] text-muted-foreground">{item.text}</p>
                  </div>
                </li>
              ))}
            </ul>
          </div>
        </Block>
      </div>
    </Section>
  );
}

function FeatureBlock({
  title,
  description,
  className,
  children,
}: {
  title: string;
  description: string;
  className?: string;
  children: React.ReactNode;
}) {
  return (
    <Block className={cn("flex flex-col p-6 md:p-7", className)}>
      <div className="flex-1">{children}</div>
      <div className="mt-7">
        <h3 className="text-[15px] font-medium text-foreground">{title}</h3>
        <p className="mt-1.5 max-w-[52ch] text-[14px] leading-relaxed text-muted-foreground">{description}</p>
      </div>
    </Block>
  );
}

function NotificationReplica() {
  return (
    <div className="flex h-full min-h-[180px] items-center rounded-[12px] bg-surface-2 p-3">
      <div className="w-full rounded-[16px] border border-border bg-surface p-3 shadow-float" aria-hidden>
        <div className="flex gap-3">
          <LogoMark className="size-9 shrink-0" />
          <div className="min-w-0 flex-1">
            <div className="flex items-baseline justify-between gap-2">
              <p className="text-[13px] font-medium text-foreground">Break in 1 minute</p>
              <span className="text-[11px] text-muted-foreground">now</span>
            </div>
            <p className="mt-0.5 text-[12.5px] leading-snug text-muted-foreground">
              Wrap up your thought. Next: look into the distance.
            </p>
          </div>
        </div>
        <div className="mt-3 grid grid-cols-2 gap-1.5">
          <span className="rounded-[8px] bg-surface-2 py-1.5 text-center text-[12px] text-foreground">Start now</span>
          <span className="rounded-[8px] bg-surface-2 py-1.5 text-center text-[12px] text-foreground">Snooze 5 min</span>
        </div>
      </div>
    </div>
  );
}

function DisplaysReplica() {
  return (
    <div className="flex h-full min-h-[180px] items-end justify-center gap-3 rounded-[12px] bg-surface-2 px-4 pt-6 pb-5" aria-hidden>
      <Display className="w-[58%]" stand />
      <Display className="w-[36%]" laptop />
    </div>
  );
}

function Display({ className, stand, laptop }: { className?: string; stand?: boolean; laptop?: boolean }) {
  return (
    <div className={cn("flex flex-col items-center", className)}>
      <div className="relative aspect-[16/10] w-full overflow-hidden rounded-[6px] border-[3px] border-[#2a2826] bg-[#1b1d1c]">
        <div className="wallpaper absolute inset-0 opacity-40" />
        <div className="absolute inset-0 grid place-items-center bg-black/40">
          <div className="w-[46%] rounded-[5px] border border-white/15 bg-white/10 px-1.5 py-2 backdrop-blur">
            <div className="mx-auto size-2 rounded-full border border-[#4ade80]" />
            <div className="mx-auto mt-1.5 h-[3px] w-3/4 rounded-full bg-white/50" />
            <div className="mx-auto mt-1 h-[3px] w-1/2 rounded-full bg-white/25" />
          </div>
        </div>
      </div>
      {stand && (
        <>
          <div className="h-3 w-[14%] bg-[#3a3735]" />
          <div className="h-1 w-[32%] rounded-full bg-[#3a3735]" />
        </>
      )}
      {laptop && <div className="h-1.5 w-[116%] rounded-b-[6px] bg-[#3a3735]" />}
    </div>
  );
}

function ShortcutsReplica() {
  return (
    <div className="flex h-full min-h-[180px] flex-col justify-center gap-2 rounded-[12px] bg-surface-2 p-3" aria-hidden>
      <div className="flex items-center justify-between rounded-[10px] border border-border bg-surface px-3 py-2.5">
        <span className="text-[13px] text-foreground">Break now</span>
        <span className="flex gap-1">
          {["⌃", "⌥", "⌘", "B"].map((k) => (
            <kbd
              key={k}
              className="grid h-6 min-w-6 place-items-center rounded-[6px] border border-border bg-surface-2 px-1.5 font-mono text-[11.5px] text-foreground shadow-[inset_0_-1px_0_var(--border)]"
            >
              {k}
            </kbd>
          ))}
        </span>
      </div>
      <div className="flex items-center justify-between rounded-[10px] border border-border bg-surface px-3 py-2.5">
        <span className="text-[13px] text-foreground">Pause Eyezen</span>
        <span className="flex gap-1">
          {["⌃", "⌥", "⌘", "P"].map((k) => (
            <kbd
              key={k}
              className="grid h-6 min-w-6 place-items-center rounded-[6px] border border-border bg-surface-2 px-1.5 font-mono text-[11.5px] text-foreground shadow-[inset_0_-1px_0_var(--border)]"
            >
              {k}
            </kbd>
          ))}
        </span>
      </div>
      <div className="flex items-center gap-2.5 rounded-[10px] border border-border bg-surface px-3 py-2.5">
        <span className="grid size-6 place-items-center rounded-[6px] bg-gradient-to-br from-[#5b8cff] to-[#e45bd8] text-white">
          <Icon icon={CommandIcon} size={13} strokeWidth={2} />
        </span>
        <span className="text-[13px] text-foreground">Eyezen actions in Shortcuts</span>
      </div>
    </div>
  );
}
