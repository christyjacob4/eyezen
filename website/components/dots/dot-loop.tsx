"use client";

import { useEffect, useRef, useState } from "react";
import type { Rows } from "@/lib/dots/rows";
import { DotPicture } from "./dot-picture";

/** Whether the visitor has asked for less motion. False until the page has loaded. */
export const wantsStill = () => window.matchMedia("(prefers-reduced-motion: reduce)").matches;

/**
 * Counts up from 0 while its element is on screen, one step every `every`
 * milliseconds. Stays at 0 for visitors who want less motion, unless `always`.
 */
export function useSteps<E extends Element>(every: number, always = false) {
  const ref = useRef<E>(null);
  const [step, setStep] = useState(0);

  useEffect(() => {
    const el = ref.current;
    if (!el || (!always && wantsStill())) return;
    let id: ReturnType<typeof setInterval> | undefined;
    const seen = new IntersectionObserver(([entry]) => {
      clearInterval(id);
      if (entry.isIntersecting) id = setInterval(() => setStep((s) => s + 1), every);
    });
    seen.observe(el);
    return () => {
      clearInterval(id);
      seen.disconnect();
    };
  }, [every, always]);

  return [ref, step] as const;
}

/**
 * A small dot picture that plays its frames once when it first comes into
 * view, and again whenever its card (the closest `.group`) is hovered.
 */
export function DotLoop({ frames, every = 160, delay = 0, className }: { frames: readonly Rows[]; every?: number; delay?: number; className?: string }) {
  const ref = useRef<HTMLSpanElement>(null);
  const [frame, setFrame] = useState(0);

  useEffect(() => {
    const el = ref.current;
    if (!el || frames.length < 2 || wantsStill()) return;
    let id: ReturnType<typeof setInterval> | undefined;
    let wait: ReturnType<typeof setTimeout> | undefined;
    const run = () => {
      clearInterval(id);
      let n = 0;
      id = setInterval(() => {
        n++;
        setFrame(n % frames.length);
        if (n >= frames.length) clearInterval(id);
      }, every);
    };
    const card = el.closest(".group");
    card?.addEventListener("pointerenter", run);
    const seen = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) return;
        seen.disconnect();
        wait = setTimeout(run, delay);
      },
      { threshold: 1 },
    );
    seen.observe(el);
    return () => {
      clearInterval(id);
      clearTimeout(wait);
      seen.disconnect();
      card?.removeEventListener("pointerenter", run);
    };
  }, [frames, every, delay]);

  return (
    <span ref={ref} className={className}>
      <DotPicture rows={frames[frame]} />
    </span>
  );
}
