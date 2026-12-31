"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import shown from "@/lib/dots/medals-shown.json";
import { cn } from "@/lib/utils";

type Medal = { id: string; title: string; rule: string; rows: string[]; colors: Record<string, string> };
type Dot = { x: number; y: number; z: number; r: number; color: string; cx: number; cy: number };

const medals = shown as Medal[];
const N = medals.length;
const GRID = 42;
const CREAM = "#fff9ec";
const mod = (k: number) => ((k % N) + N) % N;

/** Every dot of a medal: where it sits (in cells, from the middle), how big, what colour, how high it stands. */
const dotsOf = medals.map((m) => {
  const out: Dot[] = [];
  m.rows.forEach((row, r) => {
    for (let c = 0; c < GRID; c++) {
      const letter = row[c];
      const color = m.colors[letter];
      if (!color) continue;
      const bevel = letter >= "a" && letter <= "z";
      out.push({ x: c - 20.5, y: r - 20.5, z: bevel ? 0 : 1.4, r: bevel ? 0.3 : 0.465, color, cx: ((c + 0.5) * 200) / GRID, cy: ((r + 0.5) * 200) / GRID });
    }
  });
  return out;
});

/** How the medals fall away from the middle one: where they stand, how big, how bright. */
const standing = (ax: number, size: number) => ({
  off: size * (ax < 1 ? 0.9 * ax : 0.9 + 0.45 * (ax - 1)),
  scale: 1 / (1 + 0.38 * ax),
  alpha: Math.max(0, Math.min(1, 1.35 - 0.62 * ax)) ** 1.2,
});

const TILT = 11 * (Math.PI / 180);
/** The band of light, in the app's 200 by 200 space: it is off the medal at both ends of this range. */
const SHEEN_FROM = -10;
const SHEEN_TO = 345;
const AUTO_MS = 4600;

const clamp = (v: number, lo: number, hi: number) => Math.max(lo, Math.min(hi, v));

/**
 * A shelf of award medals, drawn in dots on one canvas. The middle one tilts towards the pointer and
 * catches a band of light; the others recede like a turned shelf. Only redraws while something moves.
 */
export function AwardsCard({ className }: { className?: string }) {
  const stage = useRef<HTMLDivElement>(null);
  const canvas = useRef<HTMLCanvasElement>(null);
  const [index, setIndex] = useState(0);
  const go = useRef<(n: number, relative: boolean) => void>(() => {});
  const step = useCallback((by: number) => go.current(by, true), []);

  useEffect(() => {
    const el = stage.current!;
    const cv = canvas.current!;
    const ctx = cv.getContext("2d")!;
    const calm = window.matchMedia("(prefers-reduced-motion: reduce)");

    let W = 0;
    let H = 0;
    let dpr = 1;
    const s = {
      pos: 0, // where the shelf is, in medals (a fraction while sliding)
      to: 0, // where it's heading
      tiltX: 0, tiltY: 0, aimX: 0, aimY: 0,
      sheen: SHEEN_TO, sheenAim: SHEEN_TO,
      sweepAt: -1, // when the arrival sweep began
      hover: false,
      drag: null as null | { id: number; x: number; from: number; moved: boolean; last: number; at: number; v: number },
      visible: false,
      mine: false, // someone has touched it: no more drifting
      raf: 0,
      last: 0,
      settled: true,
    };

    const size = () => Math.min(168, W * 0.46, H - 8);

    const draw = () => {
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.clearRect(0, 0, W, H);
      const S = size();
      const cell = S / GRID;
      const mid = W / 2;
      const cy = H / 2 - 4;

      // The shelf itself: a line of small dots, fading out to the sides.
      const shelfY = cy + S / 2 + 3;
      ctx.fillStyle = CREAM;
      for (let x = (W % 8) / 2; x < W; x += 8) {
        const fade = 1 - Math.abs(x - mid) / mid;
        ctx.globalAlpha = 0.28 * clamp(fade * 1.4, 0, 1);
        ctx.beginPath();
        ctx.arc(x, shelfY, 1.3, 0, 6.2832);
        ctx.fill();
      }

      const base = Math.round(s.pos);
      for (const k of [base - 3, base + 3, base - 2, base + 2, base - 1, base + 1, base]) {
        const d = k - s.pos;
        const ax = Math.abs(d);
        const st = standing(ax, S);
        if (st.alpha < 0.02) continue;
        const px = mid + Math.sign(d) * st.off;
        const unit = cell * st.scale;
        const weight = clamp(1 - ax * 1.6, 0, 1);
        const ry = s.tiltY * weight;
        const rx = s.tiltX * weight;
        const [cyY, syY, cxX, sxX] = [Math.cos(ry), Math.sin(ry), Math.cos(rx), Math.sin(rx)];
        // Sheen only on the middle medal, and only when it has settled near the middle.
        const lit = clamp(1 - ax * 2.5, 0, 1) > 0.01 && s.sheen < SHEEN_TO - 2;
        const dots = dotsOf[mod(k)];
        ctx.globalAlpha = st.alpha;
        let paint = "";
        for (let i = 0; i < dots.length; i++) {
          const dot = dots[i];
          let x = dot.x;
          let y = dot.y;
          let scale = 1;
          if (weight > 0 && (ry || rx)) {
            const z = dot.z;
            const x1 = x * cyY + z * syY;
            const z1 = -x * syY + z * cyY;
            const y1 = y * cxX - z1 * sxX;
            const z2 = y * sxX + z1 * cxX;
            const f = 1 / (1 - z2 / 90);
            x = x1 * f;
            y = y1 * f;
            scale = f;
          }
          const on = lit && Math.abs(0.93 * dot.cx + 0.37 * dot.cy + 70 - s.sheen) < 15;
          const color = on ? CREAM : dot.color;
          if (color !== paint) ctx.fillStyle = paint = color;
          ctx.beginPath();
          ctx.arc(px + x * unit, cy + y * unit, dot.r * unit * scale, 0, 6.2832);
          ctx.fill();
        }
      }
      ctx.globalAlpha = 1;
    };

    const frame = (now: number) => {
      s.raf = 0;
      const dt = Math.min(0.05, (now - s.last) / 1000 || 0.016);
      s.last = now;
      let busy = false;

      if (!s.drag?.moved) {
        const gap = s.to - s.pos;
        if (Math.abs(gap) > 0.001) {
          s.pos += gap * (1 - Math.exp(-dt * 7.5));
          busy = true;
        } else s.pos = s.to;
      }
      if (Math.abs(s.to - s.pos) < 0.04 && !s.settled && s.drag?.moved !== true) {
        s.settled = true;
        if (!calm.matches && !s.hover && s.visible) {
          s.sweepAt = now;
        }
      }

      // The tilt and the sheen follow the pointer, or come back to rest.
      const ease = 1 - Math.exp(-dt * 9);
      s.tiltX += (s.aimX - s.tiltX) * ease;
      s.tiltY += (s.aimY - s.tiltY) * ease;
      if (Math.abs(s.aimX - s.tiltX) + Math.abs(s.aimY - s.tiltY) > 0.0005) busy = true;
      else if (!s.hover) s.tiltX = s.tiltY = 0;

      if (s.sweepAt >= 0 && !s.hover) {
        const t = (now - s.sweepAt) / 1250;
        if (t >= 1) s.sweepAt = -1;
        else s.sheenAim = SHEEN_FROM + (SHEEN_TO - SHEEN_FROM) * (t * t * (3 - 2 * t));
        busy = true;
      }
      s.sheen += (s.sheenAim - s.sheen) * (s.sweepAt >= 0 ? 1 : 1 - Math.exp(-dt * 12));
      if (Math.abs(s.sheenAim - s.sheen) > 0.3) busy = true;
      else s.sheen = s.sheenAim;

      draw();
      if (busy) s.raf = requestAnimationFrame(frame);
    };
    const kick = () => {
      if (!s.raf) {
        s.last = performance.now();
        s.raf = requestAnimationFrame(frame);
      }
    };

    const goTo = (k: number) => {
      s.mine = true;
      clearInterval(timer);
      s.to = k;
      s.settled = false;
      s.sweepAt = -1;
      s.sheenAim = SHEEN_TO;
      if (calm.matches) {
        s.pos = k;
        s.settled = true;
      }
      setIndex(mod(k));
      kick();
    };
    go.current = (n, relative) => {
      const here = Math.round(s.to);
      if (relative) return goTo(here + n);
      // An absolute medal: take the shorter way round.
      const gap = mod(n - here + Math.floor(N / 2)) - Math.floor(N / 2);
      goTo(here + gap);
    };

    const resize = () => {
      const r = el.getBoundingClientRect();
      W = r.width;
      H = r.height;
      dpr = Math.min(2, window.devicePixelRatio || 1);
      cv.width = Math.round(W * dpr);
      cv.height = Math.round(H * dpr);
      draw();
    };
    const ro = new ResizeObserver(resize);
    ro.observe(el);
    resize();

    // Drifting along by itself, until someone touches it.
    const timer: ReturnType<typeof setInterval> = setInterval(() => {
      if (calm.matches || s.mine || s.hover || !s.visible || document.hidden) return;
      s.to = Math.round(s.to) + 1;
      s.settled = false;
      s.sweepAt = -1;
      setIndex(mod(s.to));
      kick();
    }, AUTO_MS);

    const io = new IntersectionObserver(([e]) => {
      s.visible = e.isIntersecting;
      // The first time it's seen, the front medal catches the light.
      if (e.isIntersecting && s.sweepAt < 0 && s.sheen >= SHEEN_TO && s.pos === 0 && !calm.matches && !s.mine) {
        s.sweepAt = performance.now() + 500;
        kick();
      }
    });
    io.observe(el);

    const aim = (e: PointerEvent) => {
      const r = el.getBoundingClientRect();
      const S = size();
      const nx = clamp((e.clientX - (r.left + r.width / 2)) / (S / 2), -1.3, 1.3);
      const ny = clamp((e.clientY - (r.top + r.height / 2 - 4)) / (S / 2), -1.3, 1.3);
      s.aimY = nx * TILT;
      s.aimX = -ny * TILT;
      // The band follows the pointer across the medal, from one edge to the other.
      s.sheenAim = clamp(100 + 200 * (0.5 + nx / 2), SHEEN_FROM, SHEEN_TO);
      s.sweepAt = -1;
    };
    const onEnter = (e: PointerEvent) => {
      if (e.pointerType === "touch" || calm.matches) return;
      s.hover = true;
    };
    const onMove = (e: PointerEvent) => {
      const d = s.drag;
      if (d && d.id === e.pointerId) {
        const dx = e.clientX - d.x;
        if (!d.moved && Math.abs(dx) > 7) {
          d.moved = true;
          el.setPointerCapture(e.pointerId);
          s.mine = true;
          clearInterval(timer);
        }
        if (d.moved) {
          const S = size();
          s.pos = d.from - dx / (S * 0.9);
          d.v = (s.pos - d.last) / Math.max(1, e.timeStamp - d.at);
          d.last = s.pos;
          d.at = e.timeStamp;
          s.settled = false;
          setIndex(mod(Math.round(s.pos)));
          kick();
        }
        return;
      }
      if (e.pointerType === "touch" || calm.matches) return;
      s.hover = true;
      aim(e);
      kick();
    };
    const onLeave = (e: PointerEvent) => {
      if (e.pointerType === "touch") return;
      s.hover = false;
      s.aimX = s.aimY = 0;
      s.sheenAim = SHEEN_TO;
      kick();
    };
    const onDown = (e: PointerEvent) => {
      s.mine = true;
      if ((e.target as HTMLElement).closest("button")) return;
      s.drag = { id: e.pointerId, x: e.clientX, from: s.pos, moved: false, last: s.pos, at: e.timeStamp, v: 0 };
    };
    const onUp = (e: PointerEvent) => {
      const d = s.drag;
      if (!d || d.id !== e.pointerId) return;
      s.drag = null;
      if (d.moved) {
        goTo(Math.round(s.pos + clamp(d.v * 110, -0.5, 0.5)));
        return;
      }
      // A tap on a side medal brings it to the middle.
      const r = el.getBoundingClientRect();
      const S = size();
      const x = e.clientX - r.left;
      const base = Math.round(s.pos);
      let hit: number | null = null;
      for (let k = base - 3; k <= base + 3; k++) {
        const ax = Math.abs(k - s.pos);
        if (ax < 0.5) continue;
        const st = standing(ax, S);
        if (st.alpha > 0.05 && Math.abs(x - (r.width / 2 + Math.sign(k - s.pos) * st.off)) < (S * st.scale) / 2 && (hit === null || ax < Math.abs(hit - s.pos))) hit = k;
      }
      if (hit !== null) goTo(hit);
    };
    const onCancel = () => {
      if (s.drag?.moved) goTo(Math.round(s.pos));
      s.drag = null;
    };

    el.addEventListener("pointerenter", onEnter);
    el.addEventListener("pointermove", onMove);
    el.addEventListener("pointerleave", onLeave);
    el.addEventListener("pointerdown", onDown);
    el.addEventListener("pointerup", onUp);
    el.addEventListener("pointercancel", onCancel);
    const onCalm = () => {
      s.aimX = s.aimY = s.tiltX = s.tiltY = 0;
      s.sheen = s.sheenAim = SHEEN_TO;
      s.sweepAt = -1;
      s.pos = s.to;
      draw();
    };
    calm.addEventListener("change", onCalm);

    return () => {
      cancelAnimationFrame(s.raf);
      clearInterval(timer);
      ro.disconnect();
      io.disconnect();
      calm.removeEventListener("change", onCalm);
      el.removeEventListener("pointerenter", onEnter);
      el.removeEventListener("pointermove", onMove);
      el.removeEventListener("pointerleave", onLeave);
      el.removeEventListener("pointerdown", onDown);
      el.removeEventListener("pointerup", onUp);
      el.removeEventListener("pointercancel", onCancel);
    };
  }, []);

  const key = (e: React.KeyboardEvent) => {
    if (e.key === "ArrowRight" || e.key === "ArrowDown") step(1);
    else if (e.key === "ArrowLeft" || e.key === "ArrowUp") step(-1);
    else if (e.key === "Home") go.current(0, false);
    else if (e.key === "End") go.current(N - 1, false);
    else return;
    e.preventDefault();
  };

  const here = medals[index];
  const ring = "focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-sky";
  const arrow = cn(
    "absolute top-1/2 z-10 grid size-11 -translate-y-1/2 place-items-center rounded-full bg-cream/10 text-cream transition-colors duration-200 hover:bg-cream/20 active:bg-cream/25",
    ring,
  );

  return (
    <article className={cn("flex flex-col overflow-hidden rounded-[10px] bg-ink text-cream", className)}>
      <div className="px-3 pt-6 lg:px-6 lg:pt-8">
        <div
          ref={stage}
          role="group"
          aria-roledescription="carousel"
          aria-label="Awards"
          tabIndex={0}
          onKeyDown={key}
          className={cn("relative h-[172px] touch-pan-y select-none rounded-[10px] outline-none", "focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-sky")}
        >
          <canvas ref={canvas} aria-hidden className="absolute inset-0 size-full" />
          <button type="button" onClick={() => step(-1)} aria-label={`Previous award, ${medals[mod(index - 1)].title}`} className={cn(arrow, "left-0 max-sm:hidden")}>
            <Chevron flip />
          </button>
          <button type="button" onClick={() => step(1)} aria-label={`Next award, ${medals[mod(index + 1)].title}`} className={cn(arrow, "right-0 max-sm:hidden")}>
            <Chevron />
          </button>
        </div>

        {/* Fixed height, so the card never changes size whichever medal is in the middle. */}
        <div aria-live="polite" aria-atomic="true" className="mt-2 flex h-[54px] flex-col items-center text-center">
          <p className="text-[19px] leading-[1.25] font-[550]">{here.title}</p>
          <p className="mt-0.5 soft text-[16px] leading-[1.3]">{here.rule}</p>
        </div>

        <div className="flex items-center justify-center max-sm:mt-2 max-sm:mb-3" role="group" aria-label="Choose an award">
          <button type="button" onClick={() => step(-1)} aria-label={`Previous award, ${medals[mod(index - 1)].title}`} className={cn(arrow, "static -my-3 -translate-y-0 sm:hidden")}>
            <Chevron flip />
          </button>
          {medals.map((m, i) => (
            <button
              key={m.id}
              type="button"
              aria-label={m.title}
              aria-current={i === index ? "true" : undefined}
              onClick={() => go.current(i, false)}
              className={cn("group grid size-6 place-items-center rounded-full", ring)}
            >
              <span className={cn("block size-[7px] rounded-full transition-[transform,background-color] duration-200", i === index ? "scale-125 bg-sun" : "bg-cream/35 group-hover:bg-cream/60")} />
            </button>
          ))}
          <button type="button" onClick={() => step(1)} aria-label={`Next award, ${medals[mod(index + 1)].title}`} className={cn(arrow, "static -my-3 -translate-y-0 sm:hidden")}>
            <Chevron />
          </button>
        </div>
      </div>

      <div className="mt-auto p-6 pt-6 lg:p-8 lg:pt-6">
        <h3 className="display text-[clamp(28px,2.25vw,36px)] leading-[1.05] tracking-[-0.035em]">Awards worth keeping</h3>
        <p className="mt-3 max-w-[34em] soft text-[17px] leading-[1.42]">Close your rings, keep a streak, and watch the shelf fill up.</p>
      </div>
    </article>
  );
}

function Chevron({ flip }: { flip?: boolean }) {
  return (
    <svg width="18" height="18" viewBox="0 0 18 18" fill="none" aria-hidden className={flip ? "-scale-x-100" : undefined}>
      <path d="M6.5 3.5 12 9l-5.5 5.5" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}
