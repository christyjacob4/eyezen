"use client";

import { useEffect, useRef, useState } from "react";
import { DotPicture, Dots } from "@/components/dots/dot-picture";
import { wantsStill } from "@/components/dots/dot-loop";
import art from "@/lib/dots/pictures/peeking-cat.json";
import { plot } from "@/lib/dots/rows";

/** The middle column of each eye, and the row they share. */
const EYES = [18, 39];
const EYE_ROW = 29;
const R = 6.3;
const inEye = (ex: number, ey: number) => (ex / (R + 0.5)) ** 2 + (ey / R) ** 2 <= 1;

/** The coat, with room for the eyes. */
const coat = art.rows.map((row, y) => [...row].map((c, x) => (EYES.some((e) => inEye(x - e, y - EYE_ROW)) ? "." : c)).join(""));

/** One eye, 15 by 13: yellow, with a tall pupil that looks towards (dx, dy). `lid` shuts it, from 0 to 1. */
function eye(dx: number, dy: number, lid: number) {
  return plot(15, 13, (x, y) => {
    const [ex, ey] = [x - 7, y - 6];
    if (!inEye(ex, ey)) return undefined;
    const shut = -6 + lid * 9.2;
    if (lid >= 1) return Math.abs(ey - 2.4 + (ex / 5) ** 2) < 0.62 ? "s" : "k";
    if (ey < shut) return "k";
    const [px, py] = [ex - Math.round(dx * 2.6), ey - Math.round(dy * 1.4)];
    if (px === -1 && py === -2) return "c";
    if ((px / 2.3) ** 2 + (py / 4.4) ** 2 < 1) return "k";
    return "y";
  });
}

/** Closing for four frames, shut for five, opening for five: the slow blink of a cat that trusts you. */
const BLINK = [0.25, 0.5, 0.75, 1, 1, 1, 1, 1, 0.8, 0.6, 0.4, 0.25, 0.1, 0];

/** A cat with its paws on the edge below. It watches the pointer, and blinks slowly. */
export function WatchingCat({ className }: { className?: string }) {
  const ref = useRef<HTMLDivElement>(null);
  const [look, setLook] = useState({ x: -0.6, y: 0 });
  const [lid, setLid] = useState(0);

  useEffect(() => {
    const el = ref.current;
    if (!el || wantsStill()) return;
    let timer: ReturnType<typeof setTimeout> | undefined;

    const onMove = (e: PointerEvent) => {
      const box = el.getBoundingClientRect();
      const x = e.clientX - (box.left + box.width / 2);
      const y = e.clientY - (box.top + box.height * 0.44);
      const far = Math.max(1, Math.hypot(x, y) / (box.width * 0.55));
      const next = { x: x / (box.width * 0.55) / far, y: y / (box.width * 0.55) / far };
      // Whole dots only, so there's nothing to redraw until a pupil really moves.
      setLook((was) => (Math.round(was.x * 2.6) === Math.round(next.x * 2.6) && Math.round(was.y * 1.4) === Math.round(next.y * 1.4) ? was : next));
    };

    const blink = (frame: number) => {
      setLid(BLINK[frame]);
      timer = frame < BLINK.length - 1 ? setTimeout(() => blink(frame + 1), 85) : setTimeout(() => blink(0), 4600);
    };

    const seen = new IntersectionObserver(([entry]) => {
      clearTimeout(timer);
      setLid(0);
      if (entry.isIntersecting) {
        timer = setTimeout(() => blink(0), 1600);
        window.addEventListener("pointermove", onMove, { passive: true });
      } else {
        window.removeEventListener("pointermove", onMove);
      }
    });
    seen.observe(el);
    return () => {
      clearTimeout(timer);
      seen.disconnect();
      window.removeEventListener("pointermove", onMove);
    };
  }, []);

  const rows = eye(look.x, look.y, lid);
  return (
    <div ref={ref} className={className}>
      <DotPicture rows={coat} size={0.88} label="A black and white cat peeking over the edge, watching you">
        {EYES.map((x) => (
          <Dots key={x} rows={rows} x={x - 7} y={EYE_ROW - 6} size={0.88} />
        ))}
      </DotPicture>
    </div>
  );
}
