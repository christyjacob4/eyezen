"use client";

import { useEffect, useReducer, useRef } from "react";
import { AnimatePresence, motion, useInView } from "motion/react";
import { AppleIcon, BatteryFullIcon, ToggleOnIcon, ViewIcon, Wifi01Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { exercises } from "@/lib/exercises";
import { formatClock } from "@/lib/format";
import { dayStats } from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { BreakScreen } from "./break-screen";
import { FocusCard } from "./focus-card";
import { BrandGlyph } from "@/components/brand/brand-glyph";
import { MenubarPopover } from "./menubar-popover";

const FOCUS_SECONDS = 20 * 60;
const BREAK_SECONDS = 20;
/** The menu bar's clock when the page opens: 6:02 PM, at the end of the sample Sunday. */
const OPENING_TIME = (18 * 60 + 2) * 60;
const farFocus = exercises[0];

type State = {
  /** Seconds since midnight. */
  now: number;
  remaining: number;
  total: number;
  paused: boolean;
  onBreak: boolean;
  /** The visitor asked for this break, rather than the timer running out. */
  byHand: boolean;
  breakLeft: number;
  breaks: number;
};

type Action = { type: "tick" } | { type: "togglePause" } | { type: "breakNow" } | { type: "snooze" } | { type: "snoozeBreak" } | { type: "skip" };

const initialState: State = {
  now: OPENING_TIME,
  remaining: 12 * 60 + 34,
  total: FOCUS_SECONDS,
  paused: false,
  onBreak: false,
  byHand: false,
  breakLeft: BREAK_SECONDS,
  breaks: dayStats.breaksTaken,
};

const backToWork = (state: State): State => ({
  ...state,
  onBreak: false,
  byHand: false,
  paused: false,
  remaining: FOCUS_SECONDS,
  total: FOCUS_SECONDS,
});

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case "tick": {
      const next = { ...state, now: state.now + 1 };
      if (state.onBreak) {
        return state.breakLeft <= 1 ? { ...backToWork(next), breaks: state.breaks + 1 } : { ...next, breakLeft: state.breakLeft - 1 };
      }
      if (state.paused) return next;
      if (state.remaining <= 1) return { ...next, onBreak: true, breakLeft: BREAK_SECONDS };
      return { ...next, remaining: state.remaining - 1 };
    }
    case "togglePause":
      return { ...state, paused: !state.paused };
    case "breakNow":
      return { ...state, onBreak: true, byHand: true, breakLeft: BREAK_SECONDS };
    case "snooze": {
      const remaining = state.remaining + 5 * 60;
      return { ...state, remaining, total: Math.max(state.total, remaining) };
    }
    case "snoozeBreak":
      // Like the app: end the break and come back to it after a 5-minute snooze.
      return { ...backToWork(state), remaining: 5 * 60, total: 5 * 60 };
    case "skip":
      return backToWork(state);
  }
}

/** 65040 -> "6:04 PM" */
function timeOfDay(seconds: number) {
  const minutes = Math.floor(seconds / 60);
  const hour = Math.floor(minutes / 60) % 24;
  return `${((hour + 11) % 12) + 1}:${String(minutes % 60).padStart(2, "0")} ${hour < 12 ? "AM" : "PM"}`;
}

/**
 * An interactive, HTML/CSS replica of the top-right corner of a Mac running
 * Eyezen: the menu bar item, its panel, and the break screen.
 */
export function DesktopPreview({ className }: { className?: string }) {
  const [state, dispatch] = useReducer(reducer, initialState);
  const ref = useRef<HTMLDivElement>(null);
  const inView = useInView(ref, { margin: "0px 0px -10% 0px" });

  useEffect(() => {
    if (!inView) return;
    const id = setInterval(() => dispatch({ type: "tick" }), 1000);
    return () => clearInterval(id);
  }, [inView]);

  const { onBreak } = state;
  useEffect(() => {
    if (!onBreak) return;
    // The real screen's keys, while it's up.
    const onKey = (e: KeyboardEvent) => {
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      if (e.key === "Escape") dispatch({ type: "skip" });
      else if (e.key.toLowerCase() === "s") dispatch({ type: "snoozeBreak" });
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onBreak]);

  // Past the day's goal of 12, the app counts without it.
  const breakNumber = state.breaks + 1;

  return (
    <div
      ref={ref}
      role="region"
      aria-label="Interactive preview of the Eyezen menu bar app"
      className={cn("wallpaper relative isolate overflow-clip border border-border", className)}
    >
      <MenuBar remaining={state.remaining} time={timeOfDay(state.now)} paused={state.paused} />

      <EditorWindow />

      {/*
        A freshly shared Focus Card, peeking up from the bottom of the desktop.
        It sits under the panel, so the glass blurs it where they overlap.
      */}
      <div
        aria-hidden
        className="absolute bottom-[-40px] left-[5%] hidden w-[min(400px,46%)] animate-in fade-in slide-in-from-bottom-8 fill-mode-both delay-1000 duration-700 ease-[cubic-bezier(0.22,1,0.36,1)] xl:block"
      >
        <div className="rounded-[12px] shadow-[0_28px_60px_-18px_rgb(7_11_9/0.55),0_0_0_1px_rgb(255_255_255/0.08)]">
          <FocusCard id="hero-card" responsive={false} />
        </div>
      </div>

      {/*
        The entrance animation sits on the glass panel itself: an animated
        wrapper would become the backdrop root and the blur would see nothing.
      */}
      <div className="absolute inset-x-3 top-[36px] sm:right-[clamp(12px,9%,128px)] sm:left-auto sm:w-[340px]" inert={onBreak}>
        <MenubarPopover
          remaining={state.remaining}
          total={state.total}
          paused={state.paused}
          breakAt={timeOfDay(state.now + state.remaining)}
          onTogglePause={() => dispatch({ type: "togglePause" })}
          onBreakNow={() => dispatch({ type: "breakNow" })}
          onSnooze={() => dispatch({ type: "snooze" })}
          className="mx-auto origin-top-right animate-in fade-in zoom-in-[0.97] slide-in-from-top-2 fill-mode-both delay-500 duration-500 ease-[cubic-bezier(0.22,1,0.36,1)]"
        />
      </div>

      <AnimatePresence>
        {onBreak && (
          // Over everything, the menu bar too, as on a real Mac.
          <motion.div
            key="break"
            className="absolute inset-0 z-30"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.6, ease: "easeOut" }}
          >
            <BreakScreen
              className="absolute inset-0"
              exercise={farFocus}
              remaining={state.breakLeft}
              total={BREAK_SECONDS}
              playing={inView}
              clock={timeOfDay(state.now)}
              status={`Break ${breakNumber} today`}
              secondary={{ label: "Snooze 5 min", hint: "S", onClick: () => dispatch({ type: "snoozeBreak" }) }}
              onSkip={() => dispatch({ type: "skip" })}
              skipHint="esc"
              focusSkip={state.byHand}
            />
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

function MenuBar({ remaining, time, paused }: { remaining: number; time: string; paused: boolean }) {
  return (
    <div
      className="relative z-20 flex h-[30px] items-center justify-between bg-[var(--menubar)] px-3 text-[12.5px] text-[var(--menubar-ink)] backdrop-blur-xl"
      aria-hidden
    >
      <div className="flex items-center gap-4">
        <Icon icon={AppleIcon} size={14} strokeWidth={2} />
        <span className="font-medium">Xcode</span>
        <span className="hidden gap-4 opacity-80 md:flex">
          <span>File</span>
          <span>Edit</span>
          <span>View</span>
          <span>Window</span>
          <span className="hidden xl:inline">Help</span>
        </span>
      </div>
      <div className="flex items-center gap-3">
        {/* Pressed, with the panel open under it: the menu bar's own colour, like the icons beside it. */}
        <span className={cn("flex items-center gap-1 rounded-full bg-[var(--menubar-ink)]/12 px-2 py-0.5", paused && "*:opacity-60")}>
          <BrandGlyph size={15} fallback={<Icon icon={ViewIcon} size={15} strokeWidth={1.9} />} />
          <span className="tabular font-medium">{formatClock(remaining)}</span>
        </span>
        <Icon icon={Wifi01Icon} size={14} className="hidden sm:block" />
        <Icon icon={BatteryFullIcon} size={16} className="hidden sm:block" />
        <Icon icon={ToggleOnIcon} size={15} className="hidden sm:block" />
        <span className="tabular">Sun {time}</span>
      </div>
    </div>
  );
}

const codeLines = [
  [18, 30],
  [10, 44, 20],
  [10, 26],
  [16, 38, 12],
  [16, 22, 30],
  [10],
  [10, 34],
  [16, 28, 18],
  [16, 46],
  [10],
  [4],
];

function EditorWindow() {
  return (
    <div
      className="absolute top-[58px] left-[5%] hidden h-[440px] w-[min(560px,62%)] overflow-hidden rounded-[14px] border border-[var(--glass-border)] bg-[var(--glass-strong)] shadow-glass backdrop-blur-xl md:block"
      aria-hidden
    >
      <div className="flex h-9 items-center gap-2 border-b border-[var(--glass-edge)] px-3.5">
        <span className="size-2.5 rounded-full bg-[#ff5f57]" />
        <span className="size-2.5 rounded-full bg-[#febc2e]" />
        <span className="size-2.5 rounded-full bg-[#28c840]" />
        <span className="ml-3 truncate text-[11.5px] text-muted-foreground">BreakScheduler.swift</span>
      </div>
      <div className="space-y-2.5 p-5">
        {codeLines.map((line, i) => (
          <div key={i} className="flex items-center gap-2">
            <span className="tabular w-4 text-right font-mono text-[10px] text-faint-foreground">{i + 1}</span>
            {line.map((width, j) => (
              <span
                key={j}
                className={cn(
                  "h-2 rounded-full",
                  j === 0 ? "bg-transparent" : j % 2 ? "bg-foreground/12" : "bg-[var(--series-web)]/30",
                  i === 3 && j === 1 && "bg-primary/35",
                )}
                style={{ width: `${width * 1.6}%` }}
              />
            ))}
          </div>
        ))}
      </div>
    </div>
  );
}
