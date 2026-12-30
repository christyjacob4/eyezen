"use client";

import { useEffect, useRef } from "react";
import { AnimatePresence, motion } from "motion/react";
import { Dots } from "@/components/dots/dot-picture";
import cat from "@/lib/dots/pictures/hero-cat.json";
import type { Exercise } from "@/lib/exercises";
import { formatClock } from "@/lib/format";
import { cn } from "@/lib/utils";
import { DotRow } from "./app-dots";
import { ExerciseGuide } from "./exercise-guide";

type BreakScreenProps = {
  exercise: Exercise;
  remaining: number;
  total: number;
  playing: boolean;
  /** The quiet line at the top: the clock, and which break this is. */
  clock: string;
  status: string;
  /** Left-hand action. The real screen offers Snooze; demos may use something else. */
  secondary: { label: string; hint?: string; onClick: () => void };
  onSkip: () => void;
  skipHint?: string;
  /** Moves the keyboard to Skip, for a break the visitor started themselves. */
  focusSkip?: boolean;
  className?: string;
};

const button =
  "inline-flex h-[42px] items-center gap-2.5 rounded-[7px] bg-ink px-4 text-[13.5px] whitespace-nowrap text-cream transition-colors hover:bg-[#2c3a33] pointer-coarse:h-11";

/**
 * The break screen by day: a meadow in halftone, and a cat that has already
 * turned its back on the laptop. The exercise is acted out inside a ring of
 * dots that goes out a second at a time. Fills its container.
 */
export function BreakScreen({
  exercise,
  remaining,
  total,
  playing,
  clock,
  status,
  secondary,
  onSkip,
  skipHint,
  focusSkip = false,
  className,
}: BreakScreenProps) {
  const skip = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (focusSkip) skip.current?.focus({ preventScroll: true });
  }, [focusSkip]);

  return (
    <div className={cn("@container relative isolate flex flex-col overflow-hidden bg-sky text-ink", className)}>
      <Meadow />

      <div className="flex justify-between gap-4 px-5 pt-4 text-[13px] text-ink/78 sm:px-6 sm:pt-5">
        <p className="tabular">{clock}</p>
        <p className="tabular">{status}</p>
      </div>

      <div className="grid min-h-0 flex-1 place-items-center px-5 py-3">
        <AnimatePresence mode="wait" initial={false}>
          <motion.div
            key={exercise.id}
            className="flex w-full flex-col items-center text-center"
            initial={{ opacity: 0, y: 10, filter: "blur(6px)" }}
            animate={{ opacity: 1, y: 0, filter: "blur(0px)" }}
            exit={{ opacity: 0, filter: "blur(6px)" }}
            transition={{ duration: 0.45, ease: [0.22, 1, 0.36, 1] }}
          >
            <ExerciseGuide
              exercise={exercise.id}
              elapsed={Math.max(0, total - remaining)}
              duration={total}
              playing={playing}
              className="max-w-[272px]"
            />
            <p className="app-title mt-2.5 text-[36px] leading-[1.05] text-balance sm:text-[44px]">{exercise.title}</p>
            {/* Two lines tall, so the picture holds still when the words get shorter. */}
            <p className="mt-2 min-h-[2.9em] max-w-[25em] text-[15px] leading-[1.45] text-ink/86 text-balance">{exercise.instruction}</p>
            <p className="tabular mt-1.5 text-[13.5px] text-ink/78">{timeLeft(remaining)}</p>
          </motion.div>
        </AnimatePresence>
      </div>

      <div className="flex flex-wrap justify-center gap-2 px-3 pb-4 sm:gap-2.5 sm:pb-5">
        <button type="button" onClick={secondary.onClick} className={button}>
          {secondary.label}
          {secondary.hint && <Key>{secondary.hint}</Key>}
        </button>
        <button ref={skip} type="button" onClick={onSkip} className={button}>
          Skip
          {skipHint && <Key>{skipHint}</Key>}
        </button>
        <a href="/research" className={cn(button, "max-[359px]:hidden")}>
          Why this helps
        </a>
      </div>
    </div>
  );
}

const COLUMNS = 300;
const ROWS = 47;

/** Grass that grows towards the ground, and the cat on the same grid of dots. */
function Meadow() {
  return (
    <svg viewBox={`0 0 ${COLUMNS} ${ROWS}`} preserveAspectRatio="xMinYMax slice" aria-hidden className="absolute inset-x-0 bottom-0 -z-10 h-[212px] w-full">
      {Array.from({ length: 28 }, (_, up) => {
        const grown = Math.min(1, 1 - (up - 3) / 26);
        const size = 0.09 + 0.67 * grown * grown * (3 - 2 * grown);
        return <DotRow key={up} from={0} count={COLUMNS} y={ROWS - 1 - up} size={Number(size.toFixed(3))} color={up < 3 ? "var(--leaf-deep)" : "var(--leaf)"} />;
      })}
      <g className="hidden @[940px]:block">
        <Dots rows={cat.rows} x={7} y={ROWS - 2 - cat.rows.length} />
      </g>
    </svg>
  );
}

/** The time left in plain words, as the app says it. */
function timeLeft(seconds: number) {
  if (seconds < 60) return seconds === 1 ? "1 second left" : `${seconds} seconds left`;
  return `${formatClock(seconds)} left`;
}

function Key({ children }: { children: React.ReactNode }) {
  return <kbd className="rounded-[4px] bg-cream/18 px-1.5 py-px font-sans text-[11.5px] pointer-coarse:hidden">{children}</kbd>;
}
