"use client";

import { useEffect, useRef } from "react";
import type { ExerciseId } from "@/lib/exercises";
import { GUIDE_COLUMNS, GUIDE_ROWS, guideCue, guideSpot, stillMoment } from "@/lib/dots/guides";
import { cn } from "@/lib/utils";

type GuideProps = {
  exercise: ExerciseId;
  /** Whole seconds since the exercise started. */
  elapsed: number;
  /** The exercise's length in seconds, a dot of the ring each. */
  duration: number;
  playing: boolean;
  className?: string;
};

const inks = { main: "#17211c", accent: "#ffdc3d", soft: "#fff9ec" };

/**
 * An exercise acted out in dots, inside a ring that goes out a dot a second.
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
    const family = getComputedStyle(el).fontFamily;
    const began = performance.now();
    let frame = 0;

    const draw = () => {
      const ahead = playing && !still ? Math.min(1, (performance.now() - began) / 1000) : 0;
      drawGuide(ctx, el.width, exercise, elapsed + ahead, duration, still, family);
    };
    const loop = () => {
      draw();
      frame = requestAnimationFrame(loop);
    };

    const fit = () => {
      const side = Math.round(el.clientWidth * Math.min(3, window.devicePixelRatio || 1));
      if (side > 0 && el.width !== side) {
        el.width = side;
        el.height = side;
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

  return <canvas ref={canvas} aria-hidden className={cn("block aspect-square w-full font-display", className)} />;
}

function drawGuide(ctx: CanvasRenderingContext2D, side: number, id: ExerciseId, elapsed: number, duration: number, still: boolean, family: string) {
  const middle = side / 2;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, side, side);
  const dot = (x: number, y: number, size: number, color: string) => {
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.arc(x, y, size / 2, 0, Math.PI * 2);
    ctx.fill();
  };

  // The ring: a dot for each second, going out clockwise from the top.
  const bead = side * 0.027;
  const count = Math.round(Math.min(60, Math.max(8, duration)));
  const gone = Math.min(1, elapsed / duration) * count;
  for (let i = 0; i < count; i++) {
    const angle = (Math.PI * 2 * (i + 0.5)) / count - Math.PI / 2;
    const spent = Math.min(1, Math.max(0, gone - i));
    const x = middle + (middle - bead) * Math.cos(angle);
    const y = middle + (middle - bead) * Math.sin(angle);
    if (spent < 1) dot(x, y, bead * 1.5 * (1 - 0.6 * spent), inks.main);
    else dot(x, y, bead * 0.6, "rgb(23 33 28 / 0.45)");
  }

  const t = still ? stillMoment[id] : elapsed;
  const pitch = Math.min((side * 0.68) / GUIDE_COLUMNS, (side * 0.53) / GUIDE_ROWS);
  const left = middle - (pitch * GUIDE_COLUMNS) / 2;
  const top = middle - (pitch * GUIDE_ROWS) / 2 - side * 0.035;
  for (let y = 0; y < GUIDE_ROWS; y++) {
    for (let x = 0; x < GUIDE_COLUMNS; x++) {
      const spot = guideSpot(id, x, y, t);
      if (spot && spot[1] > 0.06) dot(left + (x + 0.5) * pitch, top + (y + 0.5) * pitch, pitch * 0.88 * Math.min(1, spot[1]), inks[spot[0]]);
    }
  }

  const cue = guideCue(id, t);
  if (!cue) return;
  ctx.font = `400 ${side * 0.05}px ${family}`;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillStyle = inks.main;
  ctx.fillText(cue, middle, middle + side * 0.325);
}
