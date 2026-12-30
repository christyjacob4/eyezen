"use client";

import { useEffect, useRef } from "react";
import type { Field } from "@/lib/dots/field";

/**
 * A canvas of dots on a grid, drawn about 24 times a second while it's on
 * screen. `--pitch` is a cell's width on the page. With reduced motion it
 * holds the frame at `still` seconds.
 */
export function DotCanvas({ draw, still = 0, label, className }: { draw: (field: Field) => void; still?: number; label?: string; className?: string }) {
  const canvas = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const el = canvas.current;
    const ctx = el?.getContext("2d");
    if (!el || !ctx) return;
    const calm = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const began = performance.now();
    let [size, last, frame] = [10, -1, 0];

    const paint = (time: number) => {
      ctx.clearRect(0, 0, el.width, el.height);
      const paths = new Map<string, Path2D>();
      draw({
        columns: Math.ceil(el.width / size),
        rows: Math.ceil(el.height / size),
        time,
        dot: (x, y, share, color) => {
          if (share < 0.05) return;
          let path = paths.get(color);
          if (!path) paths.set(color, (path = new Path2D()));
          const [cx, cy, r] = [(x + 0.5) * size, (y + 0.5) * size, (size * share) / 2];
          path.moveTo(cx + r, cy);
          path.arc(cx, cy, r, 0, 7);
        },
      });
      for (const [color, path] of paths) {
        ctx.fillStyle = color;
        ctx.fill(path);
      }
    };
    const loop = (now: number) => {
      frame = requestAnimationFrame(loop);
      const time = (now - began) / 1000;
      if (time - last < 1 / 25) return;
      last = time;
      paint(time);
    };
    const fit = () => {
      const ratio = Math.min(2, window.devicePixelRatio || 1);
      size = parseFloat(getComputedStyle(el).lineHeight) * ratio;
      el.width = Math.round(el.offsetWidth * ratio);
      el.height = Math.round(el.offsetHeight * ratio);
      paint(calm ? still : Math.max(0, last));
    };
    let resized: ResizeObserver | undefined;
    let seen: IntersectionObserver | undefined;
    const start = () => {
      // The observer calls `fit` as soon as it starts, which draws the first frame.
      resized = new ResizeObserver(fit);
      resized.observe(el);
      seen = new IntersectionObserver(([entry]) => {
        cancelAnimationFrame(frame);
        if (entry.isIntersecting && !calm) frame = requestAnimationFrame(loop);
      });
      seen.observe(el);
    };
    // Start after the page's first paint, so the headline never waits on the dots.
    let timer = 0;
    const wait = requestAnimationFrame(() => (timer = window.setTimeout(start)));
    return () => {
      cancelAnimationFrame(wait);
      clearTimeout(timer);
      cancelAnimationFrame(frame);
      resized?.disconnect();
      seen?.disconnect();
    };
  }, [draw, still]);

  // The line height carries a cell's width to the script, resolved to pixels.
  return <canvas ref={canvas} {...(label ? { role: "img", "aria-label": label } : { "aria-hidden": true })} className={className} style={{ lineHeight: "var(--pitch)" }} />;
}
