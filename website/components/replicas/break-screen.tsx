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
  /** Ends it with a click anywhere, as Esc does on the real one, for a break over something else. */
  onEnd?: () => void;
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
  onEnd,
  hasSound = false,
  className,
}: BreakScreenProps) {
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

  return (
    <div onClick={onEnd} className={cn("relative isolate overflow-hidden transition-colors duration-1000", className)} style={{ background: scene.ground, color: scene.text }}>
      <Picture key={scene.id} draw={draw} drawStill={drawStill} />

      <div className="absolute inset-x-0 top-0 flex items-center gap-4 px-5 pt-4 text-[13px] sm:px-6 sm:pt-5">
        <p className="tabular opacity-80">{clock}</p>
        <p className="tabular ml-auto opacity-80">{status}</p>
        {hasSound && (
          <button
            type="button"
            aria-pressed={sound}
            onClick={() => setSound((on) => !on)}
            className="relative rounded-[6px] px-3 py-1.5 whitespace-nowrap ring-1 ring-current/45 transition-opacity ring-inset before:absolute before:-inset-2 hover:opacity-80"
            style={{ background: scene.ground }}
          >
            {sound ? "Sound off" : "Sound on"}
          </button>
        )}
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
      <p className="tabular absolute inset-x-0 bottom-[4%] text-center text-[14px]">{timeLeft(remaining)}</p>
      {onEnd && (
        <button type="button" onClick={onEnd} className="sr-only">
          End the break
        </button>
      )}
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
