"use client";

import { DotCanvas } from "@/components/dots/dot-canvas";
import { screenToView, STILL } from "@/lib/dots/views";
import { site } from "@/lib/site";
import { CopyCommand } from "./copy-command";

/** Whatever's on your screen, scrolling by, until it turns into somewhere worth looking at. */
export function Hero() {
  return (
    <section id="top" aria-labelledby="hero-title" className="relative flex min-h-[min(100svh,980px)] flex-col overflow-hidden bg-ink text-cream">
      <DotCanvas
        draw={screenToView}
        still={STILL}
        label="A scrolling screen of messages, documents and calls that turns into a sea at sunset, then fireflies in tall grass, then mountains"
        className="absolute inset-0 size-full [--pitch:clamp(5px,0.56vw,9px)]"
      />
      <div className="relative flex flex-1 flex-col px-5 pt-[120px] pb-[360px] sm:px-8 lg:justify-center lg:px-[3.4vw] lg:pt-[72px] lg:pb-[110px]">
        <h1 id="hero-title" className="display max-w-[7.4em] text-[clamp(48px,6.2vw,108px)] leading-[0.95]">
          Give your eyes somewhere to go
        </h1>
        <p className="mt-6 max-w-[33em] text-[clamp(17px,1.35vw,21px)] leading-[1.42] text-cream/85 text-pretty">
          Every 20 minutes, Eyezen gets you to look up, stretch and relax your eyes. It takes 30 seconds, and it soon becomes a healthy habit.
        </p>
        <CopyCommand tone="sky" className="mt-8 self-start" />
        <p className="mt-3.5 text-[16px] text-cream/72">Paste it in Terminal. Free for {site.requirement}.</p>
      </div>
    </section>
  );
}
