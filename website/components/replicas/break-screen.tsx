"use client";

import { useEffect, useRef } from "react";
import { AnimatePresence, motion } from "motion/react";
import type { Exercise } from "@/lib/exercises";
import { formatClock } from "@/lib/format";
import { cn } from "@/lib/utils";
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

const serif = 'ui-serif, "New York", "Iowan Old Style", Georgia, serif';

/**
 * The break screen: ink on warm, dark paper. The exercise sits inside a brush
 * circle that closes over its length, with its name and one line of
 * instruction beneath. Fills its container; always dark, like the real one.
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
    <div className={cn("ink-paper dark flex flex-col text-[#e9e2d6]", className)}>
      <div className="flex justify-between gap-4 px-5 pt-4 text-[12px] text-[#e9e2d6]/65 sm:px-6 sm:pt-5">
        <p className="tabular">{clock}</p>
        <p className="tabular">{status}</p>
      </div>

      <div className="grid min-h-0 flex-1 place-items-center px-5 py-4">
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
              className="max-w-[420px]"
            />
            <p className="mt-5 text-[27px] leading-tight text-balance sm:text-[32px]" style={{ fontFamily: serif }}>
              {exercise.title}
            </p>
            {/* Two lines tall, so the picture holds still when the words get shorter. */}
            <p className="mt-2.5 min-h-[3.1em] max-w-[44ch] text-[14px] leading-[1.55] text-[#e9e2d6]/70 text-balance">
              {exercise.instruction}
            </p>
            <p className="tabular mt-1 text-[12.5px] text-[#e9e2d6]/65">{timeLeft(remaining)}</p>
          </motion.div>
        </AnimatePresence>
      </div>

      <div className="relative flex items-center justify-between px-2 pb-2 sm:px-3 sm:pb-3">
        <QuietButton onClick={secondary.onClick} hint={secondary.hint}>
          {secondary.label}
        </QuietButton>
        <a
          href="/research"
          className="absolute left-1/2 inline-flex h-11 -translate-x-1/2 items-center rounded-[8px] px-3 text-[12.5px] whitespace-nowrap text-[#e9e2d6]/65 transition-colors hover:text-[#e9e2d6] max-[359px]:hidden"
        >
          Why this helps
        </a>
        <QuietButton ref={skip} onClick={onSkip} hint={skipHint}>
          Skip
        </QuietButton>
      </div>
    </div>
  );
}

/** The time left in plain words, as the app says it. */
function timeLeft(seconds: number) {
  if (seconds < 60) return seconds === 1 ? "1 second left" : `${seconds} seconds left`;
  return `${formatClock(seconds)} left`;
}

function QuietButton({
  children,
  hint,
  onClick,
  ref,
}: {
  children: React.ReactNode;
  hint?: string;
  onClick: () => void;
  ref?: React.Ref<HTMLButtonElement>;
}) {
  return (
    <button
      ref={ref}
      type="button"
      onClick={onClick}
      className="inline-flex h-11 items-center gap-2 rounded-[8px] px-3 text-[12.5px] whitespace-nowrap text-[#e9e2d6]/65 transition-colors hover:text-[#e9e2d6]"
    >
      {children}
      {hint && (
        <kbd className="rounded-[5px] border border-[#e9e2d6]/25 px-1.5 py-px font-sans text-[10.5px] pointer-coarse:hidden">{hint}</kbd>
      )}
    </button>
  );
}
