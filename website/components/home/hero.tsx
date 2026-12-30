"use client";

import { useEffect, useState } from "react";
import { cn } from "@/lib/utils";
import { DownloadCta } from "./cta";
import { Meadow } from "./meadow";

const REST = 20;

/** Null at rest, seconds left during a break, 0 once it's done. */
function useBreak() {
  const [left, setLeft] = useState<number | null>(null);
  const resting = left !== null && left > 0;

  useEffect(() => {
    if (left === null) return;
    const id = setTimeout(() => setLeft(left > 0 ? left - 1 : null), left > 0 ? 1000 : 6000);
    return () => clearTimeout(id);
  }, [left]);

  useEffect(() => {
    if (!resting) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && setLeft(null);
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [resting]);

  return { left, resting, toggle: () => setLeft(resting ? null : REST) };
}

/**
 * The offer over the picture. The dot the cat is looking at is a real break:
 * press it, and for 20 seconds the words near you go soft while it counts.
 */
export function Hero() {
  const { left, resting, toggle } = useBreak();
  const done = left === 0;

  return (
    <section
      id="top"
      aria-labelledby="hero-title"
      className="relative overflow-hidden bg-sky [--cat:-37] [--far-x:27] [--far-y:55] [--pitch:clamp(4.4px,1.27vw,9px)] [--rows:68] lg:[--cat:-52] lg:[--far-x:26] lg:[--far-y:42] lg:[--pitch:clamp(7px,min(0.72vw,1.04svh),13px)] lg:[--rows:51] xl:[--cat:-46] xl:[--far-x:35]"
    >
      <div
        className={cn(
          "relative z-10 mx-auto max-w-[1400px] px-5 pt-[112px] text-center transition-[filter,opacity] duration-[1400ms] ease-out hover:opacity-100 hover:filter-none sm:pt-[136px]",
          resting && "opacity-45 blur-[5px]",
        )}
      >
        <h1 id="hero-title" className="display text-[clamp(52px,6.9vw,116px)] leading-[0.96] lg:whitespace-nowrap">
          Look up every 20&nbsp;minutes
        </h1>
        <p className="mx-auto mt-6 max-w-[35em] text-[clamp(18px,1.4vw,22px)] leading-[1.42] text-ink/80 text-balance">
          Your eyes weren&rsquo;t made to stare at code all day. Eyezen sits in your Mac&rsquo;s menu bar and reminds
          you to look at something far away, then gets out of your way.
        </p>
        <div className="mt-8">
          <DownloadCta />
        </div>
      </div>

      <div className="relative -mt-2 h-[calc(var(--rows)*var(--pitch))] lg:mt-0">
        <Meadow />

        {/* The far dot, its ring of twenty seconds, and the button that starts them. */}
        <button
          type="button"
          onClick={toggle}
          className="group absolute bottom-[calc(var(--far-y)*var(--pitch))] left-[calc(50%+var(--far-x)*var(--pitch))] z-10 flex -translate-x-[calc(100%-32px)] translate-y-1/2 flex-row-reverse items-center gap-2.5 text-left lg:-translate-x-8 lg:flex-row lg:gap-4"
        >
          <svg viewBox="-32 -32 64 64" aria-hidden className="size-16 shrink-0">
            <circle r="31" fill="var(--sky)" />
            {Array.from({ length: REST }, (_, i) => (
              <circle
                key={i}
                r={left !== null && i < REST - left ? 1.1 : 2.3}
                cx={(25 * Math.sin((i / REST) * Math.PI * 2)).toFixed(2)}
                cy={(-25 * Math.cos((i / REST) * Math.PI * 2)).toFixed(2)}
                fill="var(--ink)"
                className="transition-[r] duration-300"
              />
            ))}
            <circle r="13" fill="var(--sun)" className="transition-[r] duration-300 ease-out group-hover:[r:15px]" />
          </svg>
          <span className="block rounded-[6px] bg-ink px-4 py-3 whitespace-nowrap text-cream transition-colors group-hover:bg-[#2c3a33]">
            <span className="block text-[17px] leading-tight text-sun">
              {resting ? "Look past your screen" : done ? "That’s one break" : "20 feet away"}
            </span>
            <span className="tabular mt-1 block text-[15px] leading-tight text-cream/75">
              {resting ? `${left} ${left === 1 ? "second" : "seconds"} left` : done ? "Same again in 20 minutes" : "Try it, 20 seconds"}
            </span>
          </span>
        </button>
        <p className="sr-only" aria-live="polite">
          {resting ? "Look at something 20 feet away for 20 seconds. Press Escape to stop." : done ? "That’s 20 seconds. Break done." : ""}
        </p>
      </div>
    </section>
  );
}
