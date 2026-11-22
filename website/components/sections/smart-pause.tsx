import {
  ComputerVideoCallIcon,
  GameController01Icon,
  LockKeyIcon,
  Moon01Icon,
  Moon02Icon,
  SleepingIcon,
} from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { Block, Section, SectionHeader } from "@/components/ui/section";
import { cn } from "@/lib/utils";

const triggers = [
  { icon: ComputerVideoCallIcon, title: "On a call", text: "Camera or microphone in use" },
  { icon: SleepingIcon, title: "Away from the keyboard", text: "No input for a while" },
  { icon: LockKeyIcon, title: "Screen locked", text: "Picks up when you unlock" },
  { icon: Moon01Icon, title: "Mac asleep", text: "Display or system sleep" },
  { icon: GameController01Icon, title: "Playing a game", text: "Windowed or fullscreen" },
  { icon: Moon02Icon, title: "macOS Focus", text: "Pause or switch rhythm per Focus" },
];

type Span = { kind: "focus" | "break" | "paused"; minutes: number; label?: string };

// A sample morning: 9:00 to 12:00.
const morning: Span[] = [
  { kind: "focus", minutes: 20 },
  { kind: "break", minutes: 1 },
  { kind: "focus", minutes: 14 },
  { kind: "paused", minutes: 30, label: "Standup call" },
  { kind: "focus", minutes: 20 },
  { kind: "break", minutes: 1 },
  { kind: "focus", minutes: 20 },
  { kind: "break", minutes: 1 },
  { kind: "focus", minutes: 8 },
  { kind: "paused", minutes: 12, label: "Coffee" },
  { kind: "focus", minutes: 20 },
  { kind: "break", minutes: 1 },
  { kind: "focus", minutes: 18 },
  { kind: "break", minutes: 1 },
  { kind: "focus", minutes: 13 },
];

export function SmartPause() {
  return (
    <Section id="smart-pause" labelledBy="smart-pause-title" className="border-t border-border">
      <SectionHeader
        id="smart-pause-title"
        title="It knows when to wait"
        description="No break reminders in the middle of a call, a game or while you're getting coffee. Eyezen pauses itself and picks up again when you're back."
      />

      <Block className="mt-14 p-5 sm:p-7">
        <div className="flex flex-wrap items-baseline justify-between gap-2">
          <h3 className="text-[15px] font-medium text-foreground">A morning with smart pause</h3>
          <p className="text-[13px] text-muted-foreground">Sample timeline</p>
        </div>

        <div className="mt-6">
          <div>
            <div className="flex h-12 gap-[2px]" aria-hidden>
              {morning.map((span, i) => (
                <div
                  key={i}
                  className={cn(
                    "relative h-full rounded-[4px]",
                    span.kind === "focus" && "bg-primary-soft",
                    span.kind === "break" && "min-w-[4px] bg-primary",
                    span.kind === "paused" && "hatch border border-border-strong/70 bg-surface-2",
                  )}
                  style={{ flexGrow: span.minutes, flexBasis: 0 }}
                >
                  {span.label && (
                    <span className="absolute inset-0 hidden place-items-center truncate px-1 text-[11.5px] text-foreground sm:grid">
                      <span className="rounded-[4px] bg-surface/90 px-1.5 py-0.5">{span.label}</span>
                    </span>
                  )}
                </div>
              ))}
            </div>
            <div className="mt-2 flex justify-between font-mono text-[11px] text-muted-foreground" aria-hidden>
              {["9:00", "9:30", "10:00", "10:30", "11:00", "11:30", "12:00"].map((t) => (
                <span key={t} className={t.endsWith(":30") ? "tabular hidden sm:inline" : "tabular"}>
                  {t}
                </span>
              ))}
            </div>
          </div>
        </div>
        <p className="sr-only">
          Example: focus blocks with short breaks, a 30 minute call during which the timer is paused, and a coffee
          break detected as idle time. The timer resumes on its own after each pause.
        </p>

        <ul className="mt-5 flex flex-wrap gap-x-5 gap-y-2 text-[12.5px] text-muted-foreground">
          <li className="inline-flex items-center gap-2">
            <span className="size-2.5 rounded-[3px] bg-primary-soft ring-1 ring-primary/30 ring-inset" />
            Focus
          </li>
          <li className="inline-flex items-center gap-2">
            <span className="size-2.5 rounded-[3px] bg-primary" />
            Break
          </li>
          <li className="inline-flex items-center gap-2">
            <span className="hatch size-2.5 rounded-[3px] ring-1 ring-border-strong ring-inset" />
            Paused automatically
          </li>
        </ul>

        <ul className="mt-7 grid grid-cols-1 gap-px overflow-hidden rounded-[12px] border border-border bg-border sm:grid-cols-2 lg:grid-cols-3">
          {triggers.map((t) => (
            <li key={t.title} className="flex items-start gap-3 bg-surface p-4">
              <span className="grid size-8 shrink-0 place-items-center rounded-[8px] bg-surface-2 text-foreground">
                <Icon icon={t.icon} size={16} />
              </span>
              <div>
                <p className="text-[13.5px] text-foreground">{t.title}</p>
                <p className="text-[12.5px] text-muted-foreground">{t.text}</p>
              </div>
            </li>
          ))}
        </ul>
      </Block>
    </Section>
  );
}
