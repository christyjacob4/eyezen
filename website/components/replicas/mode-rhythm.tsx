"use client";

import { useId, useState } from "react";
import { motion } from "motion/react";
import { cn } from "@/lib/utils";

type Segment = { kind: "focus" | "break" | "long"; minutes: number };

type Mode = {
  id: string;
  name: string;
  summary: string;
  cycle: Segment[];
  /** Pomodoro adds a long break after every Nth focus block. */
  longEvery?: { count: number; minutes: number };
};

const modes: Mode[] = [
  {
    id: "eye-care",
    name: "Eye Care",
    summary: "20 min focus, then look 20 ft away for 20 s.",
    cycle: [
      { kind: "focus", minutes: 20 },
      { kind: "break", minutes: 20 / 60 },
    ],
  },
  {
    id: "pomodoro",
    name: "Pomodoro",
    summary: "25 min focus, 5 min break, and a 15 min break every fourth round.",
    cycle: [
      { kind: "focus", minutes: 25 },
      { kind: "break", minutes: 5 },
    ],
    longEvery: { count: 4, minutes: 15 },
  },
  {
    id: "deep-work",
    name: "Deep Work",
    summary: "50 min of focus, then a proper 10 min break.",
    cycle: [
      { kind: "focus", minutes: 50 },
      { kind: "break", minutes: 10 },
    ],
  },
  {
    id: "custom",
    name: "Custom",
    summary: "Your own focus and break lengths. Shown here: 35 and 5.",
    cycle: [
      { kind: "focus", minutes: 35 },
      { kind: "break", minutes: 5 },
    ],
  },
];

const WINDOW_MINUTES = 150;

function buildTimeline(mode: Mode): Segment[] {
  const out: Segment[] = [];
  let elapsed = 0;
  let round = 0;
  while (elapsed < WINDOW_MINUTES) {
    for (const seg of mode.cycle) {
      let next = seg;
      if (seg.kind === "break" && mode.longEvery) {
        round += 1;
        if (round % mode.longEvery.count === 0) next = { kind: "long", minutes: mode.longEvery.minutes };
      }
      const minutes = Math.min(next.minutes, WINDOW_MINUTES - elapsed);
      if (minutes <= 0) break;
      out.push({ ...next, minutes });
      elapsed += minutes;
    }
  }
  return out;
}

export function ModeRhythm() {
  const [active, setActive] = useState(modes[0].id);
  const mode = modes.find((m) => m.id === active) ?? modes[0];
  const timeline = buildTimeline(mode);
  const groupId = useId();

  return (
    <div>
      <div
        role="group"
        aria-label="Break mode"
        className="grid grid-cols-2 gap-0.5 rounded-[10px] border border-border bg-surface-2 p-0.5 sm:inline-flex"
      >
        {modes.map((m) => {
          const selected = m.id === active;
          return (
            <button
              key={m.id}
              type="button"
              aria-pressed={selected}
              onClick={() => setActive(m.id)}
              className={cn(
                "relative h-8 shrink-0 rounded-[8px] px-3 text-[13px] whitespace-nowrap transition-colors pointer-coarse:h-10",
                selected ? "text-foreground" : "text-muted-foreground hover:text-foreground",
              )}
            >
              {selected && (
                <motion.span
                  layoutId={`${groupId}-pill`}
                  className="absolute inset-0 rounded-[8px] border border-border bg-surface shadow-block"
                  transition={{ type: "spring", bounce: 0.15, duration: 0.4 }}
                />
              )}
              <span className="relative">{m.name}</span>
            </button>
          );
        })}
      </div>

      <p className="mt-4 min-h-[2.75em] max-w-[52ch] text-[14px] leading-relaxed text-muted-foreground sm:min-h-0" aria-live="polite">
        {mode.summary}
      </p>

      <div className="mt-6">
        <div className="flex h-10 gap-[2px] overflow-hidden rounded-[8px]" aria-hidden>
          {timeline.map((seg, i) => (
            <motion.span
              key={`${mode.id}-${i}`}
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              transition={{ duration: 0.25, delay: i * 0.015 }}
              className={cn(
                "h-full rounded-[3px]",
                seg.kind === "focus" && "bg-primary-soft",
                seg.kind === "break" && "min-w-[3px] bg-primary",
                seg.kind === "long" && "min-w-[3px] bg-primary-deep",
              )}
              style={{ flexGrow: seg.minutes, flexBasis: 0 }}
            />
          ))}
        </div>
        <div className="mt-2 flex justify-between font-mono text-[11px] text-muted-foreground" aria-hidden>
          {[0, 30, 60, 90, 120, 150].map((m) => (
            <span key={m} className="tabular">
              {m === 0 ? "now" : `${m}m`}
            </span>
          ))}
        </div>
        <ul className="mt-4 flex flex-wrap gap-x-5 gap-y-2 text-[12.5px] text-muted-foreground">
          <li className="inline-flex items-center gap-2">
            <span className="size-2.5 rounded-[3px] bg-primary-soft ring-1 ring-primary/30 ring-inset" />
            Focus
          </li>
          <li className="inline-flex items-center gap-2">
            <span className="size-2.5 rounded-[3px] bg-primary" />
            Break
          </li>
          {mode.longEvery && (
            <li className="inline-flex items-center gap-2">
              <span className="size-2.5 rounded-[3px] bg-primary-deep" />
              Long break
            </li>
          )}
        </ul>
      </div>
    </div>
  );
}
