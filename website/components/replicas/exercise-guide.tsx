"use client";

import { motion } from "motion/react";
import { Icon } from "@/components/ui/icon";
import type { Exercise } from "@/lib/exercises";
import { cn } from "@/lib/utils";

type GuideProps = {
  exercise: Exercise;
  /** Seconds since the exercise started; drives counters and labels. */
  elapsed: number;
  playing: boolean;
  className?: string;
};

/** The animated guide shown in the middle of the break screen. */
export function ExerciseGuide({ exercise, elapsed, playing, className }: GuideProps) {
  return (
    <div className={cn("relative grid h-36 w-full place-items-center", className)} aria-hidden>
      {exercise.id === "far-focus" && <FarFocus playing={playing} />}
      {exercise.id === "blink" && <Blink playing={playing} elapsed={elapsed} />}
      {exercise.id === "movements" && <Movements playing={playing} />}
      {exercise.id === "near-far" && <NearFar playing={playing} elapsed={elapsed} />}
      {exercise.id === "palming" && <Breathe playing={playing} elapsed={elapsed} />}
      {exercise.longBreakOnly && <Breathe playing={playing} elapsed={elapsed} icon={exercise.icon} />}
    </div>
  );
}

const loop = (duration: number, playing: boolean, delay = 0) =>
  playing
    ? { duration, delay, repeat: Infinity, ease: "easeInOut" as const }
    : { duration: 0.3 };

function FarFocus({ playing }: { playing: boolean }) {
  return (
    <div className="relative grid size-36 place-items-center">
      <div className="absolute inset-x-[-40%] top-1/2 h-px bg-gradient-to-r from-transparent via-white/25 to-transparent" />
      {[0, 1, 2].map((i) => (
        <motion.span
          key={i}
          className="absolute rounded-full border border-[var(--primary)]"
          style={{ width: 144, height: 144 }}
          initial={{ scale: 1, opacity: 0 }}
          animate={playing ? { scale: [1, 0.12], opacity: [0, 0.55, 0] } : { scale: 0.55 - i * 0.18, opacity: 0.35 }}
          transition={loop(4.5, playing, i * 1.5)}
        />
      ))}
      <span className="size-2 rounded-full bg-[var(--primary)] shadow-[0_0_16px_var(--primary-glow)]" />
    </div>
  );
}

function Blink({ playing, elapsed }: { playing: boolean; elapsed: number }) {
  const count = Math.min(15, Math.floor(elapsed / 2) + 1);
  return (
    <div className="flex flex-col items-center gap-3">
      <svg viewBox="0 0 120 64" className="w-32 overflow-visible">
        <motion.g
          style={{ originX: "50%", originY: "50%" }}
          animate={playing ? { scaleY: [1, 1, 0.06, 0.06, 1] } : { scaleY: 1 }}
          transition={
            playing
              ? { duration: 2, times: [0, 0.35, 0.5, 0.75, 1], repeat: Infinity, ease: "easeInOut" }
              : { duration: 0.3 }
          }
        >
          <path
            d="M4 32 C 28 4, 92 4, 116 32 C 92 60, 28 60, 4 32 Z"
            fill="rgb(255 255 255 / 0.06)"
            stroke="rgb(255 255 255 / 0.55)"
            strokeWidth="1.5"
          />
          <circle cx="60" cy="32" r="15" fill="none" stroke="var(--primary)" strokeWidth="1.5" />
          <circle cx="60" cy="32" r="6" fill="var(--primary)" />
        </motion.g>
      </svg>
      <p className="tabular font-mono text-[12px] text-white/60">{count} / 15</p>
    </div>
  );
}

function Movements({ playing }: { playing: boolean }) {
  // Center, left, right, center, up, down, center, then both diagonals.
  const x = [0, -78, 78, 0, 0, 0, 0, -60, 60, 0, 60, -60, 0];
  const y = [0, 0, 0, 0, -48, 48, 0, -40, 40, 0, -40, 40, 0];
  return (
    <div className="relative h-32 w-52 rounded-[12px] border border-white/10">
      <div className="absolute inset-x-3 top-1/2 h-px bg-white/10" />
      <div className="absolute inset-y-3 left-1/2 w-px bg-white/10" />
      <motion.span
        className="absolute top-1/2 left-1/2 -mt-2 -ml-2 size-4 rounded-full bg-[var(--primary)] shadow-[0_0_18px_var(--primary-glow)]"
        animate={playing ? { x, y } : { x: 0, y: 0 }}
        transition={playing ? { duration: 13, repeat: Infinity, ease: "easeInOut" } : { duration: 0.3 }}
      />
    </div>
  );
}

function NearFar({ playing, elapsed }: { playing: boolean; elapsed: number }) {
  const near = Math.floor(elapsed / 3) % 2 === 0;
  return (
    <div className="flex flex-col items-center gap-4">
      <div className="grid size-24 place-items-center">
        <motion.span
          className="block size-10 rounded-full border-2 border-[var(--primary)] bg-[var(--primary-soft)]"
          animate={{ scale: near ? 1.5 : 0.35 }}
          transition={{ duration: 1.4, ease: "easeInOut" }}
        />
      </div>
      <p className="text-[12px] text-white/60">{playing ? (near ? "Near" : "Far") : "Near, then far"}</p>
    </div>
  );
}

function Breathe({
  playing,
  elapsed,
  icon,
}: {
  playing: boolean;
  elapsed: number;
  icon?: Exercise["icon"];
}) {
  const breathingIn = Math.floor(elapsed / 4) % 2 === 0;
  return (
    <div className="flex flex-col items-center gap-3">
      <div className="relative grid size-24 place-items-center">
        <motion.span
          className="absolute inset-0 rounded-full bg-[var(--primary-soft)] ring-1 ring-[var(--primary)]/40"
          animate={playing ? { scale: [0.78, 1, 0.78] } : { scale: 0.9 }}
          transition={loop(8, playing)}
        />
        {icon ? (
          <Icon icon={icon} size={30} className="relative text-[var(--primary)]" />
        ) : (
          <span className="relative size-3 rounded-full bg-[var(--primary)]" />
        )}
      </div>
      <p className="text-[12px] text-white/60">
        {icon ? "Long break" : playing ? (breathingIn ? "Breathe in" : "Breathe out") : "Breathe slowly"}
      </p>
    </div>
  );
}
