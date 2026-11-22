"use client";

import { AnimatePresence, motion } from "motion/react";
import { formatClock } from "@/lib/format";
import type { Exercise } from "@/lib/exercises";
import { cn } from "@/lib/utils";
import { ExerciseGuide } from "./exercise-guide";
import { ProgressRing } from "./progress-ring";

type BreakCardProps = {
  exercise: Exercise;
  remaining: number;
  total: number;
  playing: boolean;
  step: number;
  steps: number;
  /** Left-hand action. The real overlay offers Snooze; demos may use something else. */
  secondaryLabel?: string;
  onSecondary?: () => void;
  onSkip?: () => void;
  className?: string;
};

/**
 * The glass card at the center of Eyezen's full-screen break overlay.
 * Always rendered in the dark palette, like the real overlay.
 */
export function BreakCard({
  exercise,
  remaining,
  total,
  playing,
  step,
  steps,
  secondaryLabel = "Snooze 5 min",
  onSecondary,
  onSkip,
  className,
}: BreakCardProps) {
  const elapsed = Math.max(0, total - remaining);

  return (
    <div
      className={cn(
        "dark w-full max-w-[380px] rounded-[24px] border border-white/10 bg-[rgb(28_27_26/0.55)] p-6 text-center text-white shadow-[0_30px_80px_-20px_rgb(0_0_0/0.7)] backdrop-blur-2xl",
        className,
      )}
    >
      <AnimatePresence mode="wait" initial={false}>
        <motion.div
          key={exercise.id}
          initial={{ opacity: 0, y: 6 }}
          animate={{ opacity: 1, y: 0 }}
          exit={{ opacity: 0, y: -6 }}
          transition={{ duration: 0.25, ease: "easeOut" }}
        >
          <p className="text-[12px] text-white/55">{exercise.longBreakOnly ? "Long break" : "Eye break"}</p>
          <h3 className="mt-1.5 text-[22px] leading-tight font-medium tracking-[-0.02em] text-balance">{exercise.title}</h3>
          <p className="mx-auto mt-2 max-w-[30ch] text-[13.5px] leading-relaxed text-white/65 text-pretty">
            {exercise.instruction}
          </p>
          <ExerciseGuide exercise={exercise} elapsed={elapsed} playing={playing} className="mt-4" />
        </motion.div>
      </AnimatePresence>

      <div className="mt-4 flex items-center justify-center gap-4">
        <ProgressRing
          progress={remaining / total}
          size={56}
          stroke={4}
          trackClassName="stroke-white/10"
          barClassName="stroke-[var(--primary)]"
        >
          <span className="tabular font-mono text-[12px] text-white/90">{formatClock(remaining)}</span>
        </ProgressRing>
      </div>

      <div className={cn("mt-4 flex justify-center gap-1.5", steps < 2 && "hidden")} aria-hidden>
        {Array.from({ length: steps }, (_, i) => (
          <span
            key={i}
            className={cn(
              "h-1.5 rounded-full transition-all duration-300",
              i === step ? "w-4 bg-[var(--primary)]" : i < step ? "w-1.5 bg-white/50" : "w-1.5 bg-white/20",
            )}
          />
        ))}
      </div>

      <div className="mt-5 grid grid-cols-2 gap-2">
        <OverlayButton onClick={onSecondary}>{secondaryLabel}</OverlayButton>
        <OverlayButton onClick={onSkip}>Skip</OverlayButton>
      </div>
    </div>
  );
}

function OverlayButton({ children, onClick }: { children: React.ReactNode; onClick?: () => void }) {
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={!onClick}
      className="h-9 rounded-[10px] bg-white/[0.08] text-[13px] text-white/90 ring-1 ring-white/10 transition-colors ring-inset hover:bg-white/[0.14] disabled:cursor-default"
    >
      {children}
    </button>
  );
}
