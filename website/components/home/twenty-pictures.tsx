"use client";

import { DotPicture } from "@/components/dots/dot-picture";
import { useSteps } from "@/components/dots/dot-loop";
import { dotText, plot, stamp } from "@/lib/dots/rows";

const W = 38;
const H = 26;

/**
 * A display on its stand, with the menu bar along the top. The screen is an odd
 * number of dots each way (35 by 21), so the 25 by 7 clock has the same number of
 * dots on both sides of it and above and below, and the stand sits on the middle
 * column. The picture is one dot wider than the others in its row so that it has one.
 */
const SW = 35;
const SH = 21;
const PW = SW + 4;
const screenX = 2;
const display = plot(PW, H, (x, y) => {
  const sx = x - screenX;
  const mid = Math.floor(PW / 2);
  if (sx >= 0 && sx < SW && y < SH) {
    if ((sx === 0 || sx === SW - 1) && (y === 0 || y === SH - 1)) return;
    if (y === 2 && ((sx >= 2 && sx <= 3) || (sx >= 5 && sx <= 7) || (sx >= 9 && sx <= 11))) return "c";
    if (y === 2 && sx >= 28 && sx <= 31) return "y";
    return "k";
  }
  if (y >= SH && y < SH + 3 && Math.abs(x - mid) <= 2) return "k";
  if (y >= SH + 3 && Math.abs(x - mid) <= 7) return "k";
});

/** The clock on the display, in the middle of the screen. */
export const timerRows = (clock: string) =>
  stamp(display, { x: screenX + (SW - 25) / 2, y: (SH - 7) / 2, rows: dotText(clock, "y") });

/** Twenty minutes, counting down on a display while you look at it. */
export function TimerPicture({ className }: { className?: string }) {
  const [ref, step] = useSteps<HTMLDivElement>(1000, true);
  const left = 1200 - (step % 1200);
  const clock = `${String(Math.floor(left / 60)).padStart(2, "0")}:${String(left % 60).padStart(2, "0")}`;
  return (
    <div ref={ref} className={className}>
      <DotPicture rows={timerRows(clock)} />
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
