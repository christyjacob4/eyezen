"use client";

import { DotPicture } from "@/components/dots/dot-picture";
import { useSteps } from "@/components/dots/dot-loop";
import { dotText, plot, stamp } from "@/lib/dots/rows";

const W = 38;
const H = 26;

/** A display on its stand, with the menu bar along the top. */
const display = plot(W, H, (x, y) => {
  const corner = (x === 2 || x === 35) && (y === 0 || y === 19);
  if (x >= 2 && x <= 35 && y >= 0 && y <= 19 && !corner) {
    if (y === 2 && ((x >= 4 && x <= 5) || (x >= 7 && x <= 9) || (x >= 11 && x <= 13))) return "c";
    if (y === 2 && x >= 30 && x <= 33) return "y";
    return "k";
  }
  if (y >= 20 && y <= 23 && x >= 16 && x <= 21) return "k";
  if (y >= 24 && x >= 12 && x <= 25) return "k";
});

/** Twenty minutes, counting down on a display while you look at it. */
export function TimerPicture({ className }: { className?: string }) {
  const [ref, step] = useSteps<HTMLDivElement>(1000, true);
  const left = 1200 - (step % 1200);
  const clock = `${String(Math.floor(left / 60)).padStart(2, "0")}:${String(left % 60).padStart(2, "0")}`;
  return (
    <div ref={ref} className={className}>
      <DotPicture rows={stamp(display, { x: 7, y: 8, rows: dotText(clock, "y") })} />
    </div>
  );
}

const CX = 18.5;
const CY = 12.5;

/** An eye whose iris fills over twenty steps. `lid` closes it, from 0 to 1. */
function eye(filled: number, lid: number) {
  return plot(W, H, (x, y) => {
    const dx = (x - CX) / 18.8;
    const reach = 11.6 * Math.pow(Math.max(0, 1 - dx * dx), 0.72);
    const low = CY + reach;
    const high = CY - reach + lid * (2 * reach - 1.4);
    if (Math.abs(dx) > 1 || y < high - 0.5 || y > low + 0.5) return lid > 0 && Math.abs(dx) <= 1 && y >= CY - reach - 0.5 && y < high ? "k" : undefined;
    if (y < high + 1.15 || y > low - 1.15 || Math.abs(dx) > 0.96) return "k";
    const away = Math.hypot(x - CX, y - CY);
    if (away < 2.7) return "y";
    if (away < 7.9) {
      const turn = (Math.atan2(x - CX, CY - y) / (Math.PI * 2) + 1) % 1;
      if (away > 4.4 && away < 6.9 && turn * 20 < filled) return "g";
      return "k";
    }
    return "s";
  });
}

/** Twenty seconds: the ring round the pupil fills once a second, then the eye blinks. */
export function EyePicture({ className }: { className?: string }) {
  const [ref, step] = useSteps<HTMLDivElement>(125);
  const cycle = step % 184;
  const filled = step === 0 ? 14 : Math.min(20, Math.floor(cycle / 8));
  const blink = [0.35, 0.8, 1, 1, 0.8, 0.35][cycle - 170] ?? 0;
  return (
    <div ref={ref} className={className}>
      <DotPicture rows={eye(filled, blink)} />
    </div>
  );
}
