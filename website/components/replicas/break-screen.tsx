"use client";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { AnimatePresence, motion } from "motion/react";
import { DotCanvas } from "@/components/dots/dot-canvas";
import { cueAt, drawBreak } from "@/lib/calm/break";
import { ideas } from "@/lib/calm/ideas";
import { createSceneSound } from "@/lib/calm/sound";
import type { Field } from "@/lib/dots/field";
import type { Exercise, ExerciseId } from "@/lib/exercises";
import { formatClock } from "@/lib/format";
import { cn } from "@/lib/utils";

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
  /** Offers the scene's sound, off until it's asked for. */
  hasSound?: boolean;
  className?: string;
};

/** In the app the scenes take turns. Here each exercise has its own, so picking one shows another. */
const sceneFor: Record<ExerciseId, string> = {
  "far-focus": "pond",
  blink: "snow",
  movements: "night",
  "near-far": "hills",
  palming: "fireflies",
  stretch: "petals",
  hydrate: "deep",
  walk: "aurora",
};
const places = { upper: "top-[17%]", middle: "top-[36%]", lower: "top-[58%]" };

const button = "inline-flex h-[42px] items-center gap-2.5 rounded-[7px] px-4 text-[13.5px] whitespace-nowrap transition-opacity hover:opacity-85 pointer-coarse:h-11";

/**
 * The break screen: a calm scene made of dots, all over the display. Looking into the distance has
 * nothing on it but a line of words that leaves; the other exercises are led by a slow guide in the
 * middle. Fills its container.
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
  hasSound = false,
  className,
}: BreakScreenProps) {
  const skip = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (focusSkip) skip.current?.focus({ preventScroll: true });
  }, [focusSkip]);

  const scene = ideas.find((i) => i.id === sceneFor[exercise.id])!;
  const elapsed = Math.max(0, total - remaining);
  // The countdown ticks in whole seconds. In between, the picture runs on its own clock, never more than a second ahead.
  const tick = useRef({ elapsed, at: 0, playing });
  useEffect(() => {
    tick.current = { elapsed, at: performance.now(), playing };
  }, [elapsed, playing, exercise.id]);
  const now = useCallback(() => {
    const { elapsed, at, playing } = tick.current;
    return elapsed + (playing && at ? Math.min(1, (performance.now() - at) / 1000) : 0);
  }, []);
  const draw = useCallback((f: Field) => drawBreak(f, { scene, exercise: exercise.id, t: now(), length: total }), [scene, exercise.id, now, total]);
  const drawStill = useCallback((f: Field) => drawBreak(f, { scene, exercise: exercise.id, t: f.time, length: total }), [scene, exercise.id, total]);

  const [sound, setSound] = useState(false);
  const player = useMemo(() => createSceneSound(), []);
  useEffect(() => {
    if (sound && playing) player.start(scene, now);
    else player.stop();
  }, [sound, playing, scene, now, player]);
  useEffect(() => () => player.stop(), [player]);

  const looking = exercise.id === "far-focus";
  const cue = cueAt(exercise.id, elapsed);
  const paint = { background: scene.text, color: scene.ground };

  return (
    <div className={cn("relative isolate overflow-hidden transition-colors duration-1000", className)} style={{ background: scene.ground, color: scene.text }}>
      <Picture key={scene.id} draw={draw} drawStill={drawStill} />

      <div className="absolute inset-x-0 top-0 flex justify-between gap-4 px-5 pt-4 text-[13px] opacity-80 sm:px-6 sm:pt-5">
        <p className="tabular">{clock}</p>
        <p className="tabular">{status}</p>
      </div>

      <AnimatePresence initial={false}>
        <motion.div
          key={exercise.id}
          className={cn("absolute inset-x-0 flex flex-col items-center px-5 text-center", looking ? places[scene.words] : "top-[62%]")}
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={{ duration: 1.1, ease: "easeInOut" }}
        >
          <p className={cn("app-title leading-[1.05] text-balance", looking ? "text-[40px] sm:text-[56px]" : "text-[30px] sm:text-[38px]")}>{exercise.title}</p>
          <div className="mt-2.5 grid h-[3em] max-w-[27em] text-[15px] leading-[1.45]">
            <AnimatePresence initial={false}>
              <motion.p
                key={cue ?? "instruction"}
                className="col-start-1 row-start-1 text-balance"
                initial={{ opacity: 0 }}
                animate={{ opacity: 0.86, transition: { duration: 0.9, delay: 0.6 } }}
                exit={{ opacity: 0, transition: { duration: 0.6 } }}
              >
                {cue ?? exercise.instruction}
              </motion.p>
            </AnimatePresence>
          </div>
        </motion.div>
      </AnimatePresence>
      <p className="sr-only">{timeLeft(remaining)}</p>

      <div className="absolute inset-x-0 bottom-0 flex flex-wrap justify-center gap-2 px-3 pb-4 sm:gap-2.5 sm:pb-5">
        <button type="button" onClick={secondary.onClick} className={button} style={paint}>
          {secondary.label}
          {secondary.hint && <Key>{secondary.hint}</Key>}
        </button>
        <button ref={skip} type="button" onClick={onSkip} className={button} style={paint}>
          Skip
          {skipHint && <Key>{skipHint}</Key>}
        </button>
        {hasSound ? (
          <button type="button" aria-pressed={sound} onClick={() => setSound((on) => !on)} className={button} style={paint}>
            {sound ? "Sound off" : "Sound on"}
          </button>
        ) : (
          <a href="/research" className={cn(button, "max-[359px]:hidden")} style={paint}>
            Why this helps
          </a>
        )}
      </div>
    </div>
  );
}

/** The canvas, fading in over the scene before it. */
function Picture({ draw, drawStill }: { draw: (f: Field) => void; drawStill: (f: Field) => void }) {
  const [still, setStill] = useState(false);
  useEffect(() => {
    const id = requestAnimationFrame(() => setStill(window.matchMedia("(prefers-reduced-motion: reduce)").matches));
    return () => cancelAnimationFrame(id);
  }, []);
  return <DotCanvas draw={still ? drawStill : draw} still={9} className="absolute inset-0 -z-10 size-full [--pitch:clamp(3.6px,0.42vw,7px)]" />;
}

/** The time left in plain words, as the app says it. */
function timeLeft(seconds: number) {
  if (seconds < 60) return seconds === 1 ? "1 second left" : `${seconds} seconds left`;
  return `${formatClock(seconds)} left`;
}

function Key({ children }: { children: React.ReactNode }) {
  return <kbd className="rounded-[4px] bg-current/18 px-1.5 py-px font-sans text-[11.5px] pointer-coarse:hidden">{children}</kbd>;
}
