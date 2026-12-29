"use client";

import { useEffect, useRef } from "react";
import type { ExerciseId } from "@/lib/exercises";
import { INK_HEIGHT, INK_WIDTH, drawGuide } from "@/lib/ink";
import { cn } from "@/lib/utils";

type GuideProps = {
  exercise: ExerciseId;
  /** Whole seconds since the exercise started. */
  elapsed: number;
  /** The exercise's length in seconds, which the circle takes to close. */
  duration: number;
  playing: boolean;
  className?: string;
};

/**
 * An exercise in ink, inside the circle that paints itself over its length.
 * The countdown ticks in whole seconds; in between, the drawing runs on its
 * own clock, never more than a second ahead of it.
 */
export function ExerciseGuide({ exercise, elapsed, duration, playing, className }: GuideProps) {
  const canvas = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const el = canvas.current;
    const ctx = el?.getContext("2d");
    if (!el || !ctx) return;
    const still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const began = performance.now();
    let frame = 0;

    const draw = () => {
      const ahead = playing && !still ? Math.min(1, (performance.now() - began) / 1000) : 0;
      ctx.setTransform(el.width / INK_WIDTH, 0, 0, el.height / INK_HEIGHT, 0, 0);
      ctx.clearRect(0, 0, INK_WIDTH, INK_HEIGHT);
      drawGuide(ctx, exercise, elapsed + ahead, duration, still);
    };
    const loop = () => {
      draw();
      frame = requestAnimationFrame(loop);
    };

    const fit = () => {
      const width = Math.round(el.clientWidth * Math.min(3, window.devicePixelRatio || 1));
      const height = Math.round((width * INK_HEIGHT) / INK_WIDTH);
      if (width > 0 && (el.width !== width || el.height !== height)) {
        el.width = width;
        el.height = height;
      }
      draw();
    };
    const resized = new ResizeObserver(fit);
    resized.observe(el);
    fit();
    if (playing && !still) loop();

    return () => {
      cancelAnimationFrame(frame);
      resized.disconnect();
    };
  }, [exercise, elapsed, duration, playing]);

  return <canvas ref={canvas} aria-hidden className={cn("block aspect-[560/400] w-full", className)} />;
}
