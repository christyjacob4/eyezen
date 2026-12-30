import {
  Calendar03Icon,
  Coffee02Icon,
  CommandIcon,
  ComputerVideoCallIcon,
  GameController01Icon,
  LockKeyIcon,
  Moon01Icon,
  Moon02Icon,
  PlayIcon,
  SleepingIcon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";
import { Icon } from "@/components/ui/icon";
import { cn } from "@/lib/utils";
import { CenterHead, Ground, wide } from "./layout";
import { Mark } from "./mark";

const signals: { icon: IconSvgElement; title: string; text: string }[] = [
  { icon: ComputerVideoCallIcon, title: "A call", text: "Camera or mic in use" },
  { icon: GameController01Icon, title: "A game", text: "Windowed or not" },
  { icon: SleepingIcon, title: "You left", text: "No input for a while" },
  { icon: LockKeyIcon, title: "Locked screen", text: "Until you unlock it" },
  { icon: Moon01Icon, title: "Mac asleep", text: "Or just the display" },
  { icon: Moon02Icon, title: "A macOS Focus", text: "Pause, or switch rhythm" },
  { icon: Calendar03Icon, title: "Your hours", text: "Quiet after work" },
  { icon: CommandIcon, title: "You say so", text: "⌃⌥⌘P, any time" },
];

// The sample morning, minute by minute: 20 on, a break, 14 on, a half-hour call, and so on.
const morning: { icon: IconSvgElement; what: string; time: string; result: string }[] = [
  { icon: ViewIcon, what: "First break", time: "9:20 AM", result: "20 seconds at the window" },
  { icon: ComputerVideoCallIcon, what: "Standup", time: "9:35 AM", result: "Camera’s on, so the timer waits" },
  { icon: PlayIcon, what: "Call over", time: "10:05 AM", result: "Timer picks up where it was" },
  { icon: Coffee02Icon, what: "Coffee", time: "10:55 AM", result: "You’re away, so it waits again" },
];

const HEIGHT = 476;
const rows = [55, 177, 299, 421];
const ends = [184, 220, 256, 292];

/** A line of dots from a card to the tile in the middle, with a pulse running along it. */
function Wire({ from, to, side, delay }: { from: number; to: number; side: "in" | "out"; delay: number }) {
  const d = side === "in" ? `M0 ${from}C58 ${from} 42 ${to} 100 ${to}` : `M0 ${to}C58 ${to} 42 ${from} 100 ${from}`;
  return (
    <>
      <path d={d} vectorEffect="non-scaling-stroke" stroke="var(--ink)" strokeWidth="5" strokeLinecap="round" strokeDasharray="0 10" fill="none" />
      <path
        d={d}
        vectorEffect="non-scaling-stroke"
        stroke="var(--leaf)"
        strokeWidth="8"
        strokeLinecap="round"
        strokeDasharray="0 10 0 10 0 2000"
        className="wire-pulse"
        style={{ animationDelay: `${delay}ms` }}
        fill="none"
      />
    </>
  );
}

function Wires({ side, className }: { side: "in" | "out"; className?: string }) {
  return (
    <svg aria-hidden viewBox={`0 0 100 ${HEIGHT}`} preserveAspectRatio="none" className={cn("h-full w-full overflow-visible", className)}>
      {rows.map((y, i) => (
        <Wire key={y} from={y} to={ends[i]} side={side} delay={(side === "out" ? 2200 : 0) + [0, 900, 300, 1300][i]} />
      ))}
    </svg>
  );
}

export function Waits() {
  return (
    <Ground color="sky" id="smart-pause" labelledBy="smart-pause-title" className="overflow-hidden">
      <div className={cn(wide, "relative")}>
        <CenterHead id="smart-pause-title" title="It knows when to wait">
          No break in the middle of a call, a game or a coffee run. Eyezen pauses itself, and carries on when you&rsquo;re back.
        </CenterHead>

        {/* A faint field of dots behind the wires. */}
        <div
          aria-hidden
          className="absolute inset-x-[18%] top-[190px] -bottom-10 hidden bg-[radial-gradient(circle,rgb(23_33_28/0.16)_1.5px,transparent_2px)] mask-[radial-gradient(closest-side,#000_30%,transparent)] bg-size-[11px_11px] xl:block"
        />

        <div className="relative mt-12 grid items-start gap-y-0 xl:mt-16 xl:grid-cols-[minmax(0,30fr)_minmax(0,40fr)_minmax(0,30fr)]">
          <div>
            <h3 className="mb-3 text-[17px]">It notices</h3>
            <ul className="grid grid-cols-2 gap-3 sm:grid-cols-4 xl:h-[476px] xl:grid-cols-2 xl:grid-rows-4">
              {signals.map((s) => (
                <li key={s.title} className="flex flex-col justify-center rounded-[8px] bg-cream px-4 py-4 xl:py-0">
                  <Icon icon={s.icon} size={25} strokeWidth={1.7} />
                  <p className="mt-2.5 text-[17px] leading-tight">{s.title}</p>
                  <p className="mt-1 text-[15px] leading-tight text-ink/72">{s.text}</p>
                </li>
              ))}
            </ul>
          </div>

          <div className="relative flex flex-col items-center xl:mt-[37px] xl:grid xl:h-[476px] xl:grid-rows-[476px] xl:grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)] xl:px-3">
            <Down />
            <Wires side="in" className="hidden xl:block" />
            <div className="flex size-[230px] flex-col items-center justify-center rounded-[18px] self-center bg-leaf text-center xl:mx-0">
              <Mark plain className="size-[104px]" />
              <p className="display mt-4 text-[28px] leading-none tracking-[-0.035em]">Eyezen</p>
              <p className="mt-2 text-[16px] text-ink/85">Holds your timer</p>
            </div>
            <Wires side="out" className="hidden xl:block" />
            <Down late />
          </div>

          <div>
            <h3 className="mb-3 text-[17px]">So your morning goes like this</h3>
            <ol className="grid gap-3 sm:grid-cols-2 xl:h-[476px] xl:grid-cols-1 xl:grid-rows-4">
              {morning.map((m) => (
                <li key={m.time} className="flex items-center gap-4.5 rounded-[8px] bg-ink px-5 py-5 text-cream xl:py-0">
                  <Icon icon={m.icon} size={27} strokeWidth={1.6} />
                  <div className="min-w-0 flex-1">
                    <p className="flex justify-between gap-3 text-[15.5px] leading-tight text-cream/72">
                      {m.what}
                      <span className="tabular whitespace-nowrap">{m.time}</span>
                    </p>
                    <p className="mt-1.5 text-[17px] leading-snug">{m.result}</p>
                  </div>
                </li>
              ))}
            </ol>
          </div>
        </div>
        <p className="relative mt-6 text-[16px] text-ink/75">Focus filters and working hours come with Eyezen Pro. The rest is free.</p>
      </div>
    </Ground>
  );
}

/** The wire on narrow screens: straight down. */
function Down({ late = false }: { late?: boolean }) {
  return (
    <svg aria-hidden viewBox="0 0 10 81" className="my-3 h-[81px] w-[10px] overflow-visible xl:hidden">
      <path d="M5 .5V81" stroke="var(--ink)" strokeWidth="5" strokeLinecap="round" strokeDasharray="0 10" />
      <path
        d="M5 .5V81"
        stroke="var(--leaf)"
        strokeWidth="8"
        strokeLinecap="round"
        strokeDasharray="0 10 0 10 0 2000"
        className="wire-pulse"
        style={{ animationDelay: late ? "1200ms" : "0ms" }}
      />
    </svg>
  );
}
