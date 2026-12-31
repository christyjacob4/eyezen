"use client";

import { useEffect, useRef, useState } from "react";
import { Dots } from "@/components/dots/dot-picture";
import { plot } from "@/lib/dots/rows";
import {
  categories,
  focusMinutes,
  formatHour,
  formatMinutes,
  sampleDay,
  type Category,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";

/** The day on the card runs from 9 to 6. */
const FIRST = 9;
const LAST = 18;
const HOURS = LAST - FIRST;

/** What each kind of activity is drawn in, bottom to top. */
const stacks: { ink: string; label: string; of: Category[] }[] = [
  { ink: "g", label: "Writing", of: ["writing"] },
  { ink: "y", label: "Design", of: ["design"] },
  { ink: "s", label: "Chat and calls", of: ["communication", "meetings"] },
  { ink: "c", label: "Browsing", of: ["browsing", "entertainment", "other"] },
];

/** A steady stand-in for chance, so the server and the browser draw the same day. */
const wobble = (i: number) => {
  const n = Math.sin(i * 12.9898 + 4.1414) * 43758.5453;
  return n - Math.floor(n);
};

/** The sample day as dots: a column is a slice of time, stacked by what you were doing. */
function buildDay(cols: number, height: number) {
  const perHour = cols / HOURS;
  const slice = (HOURS * 60) / cols;
  const columns = Array.from({ length: cols }, (_, c) => {
    const from = FIRST * 60 + c * slice;
    const to = from + slice;
    const broke = sampleDay.breaks.some((b) => b >= from && b < to);
    const mins = stacks.map(({ of }) =>
      sampleDay.segments
        .filter((s) => of.includes(s.category))
        .reduce((sum, s) => sum + Math.max(0, Math.min(s.end, to) - Math.max(s.start, from)), 0),
    );
    const active = mins.reduce((a, b) => a + b, 0) / slice;
    // Some columns run taller than others, as a real day's attention does.
    const rise = 0.5 + 0.5 * Math.sin(c * 0.5) * Math.sin(c * 0.17 + 1);
    const reach = 0.45 + 0.55 * (0.6 * rise + 0.4 * wobble(c));
    const dots = broke || active === 0 ? 0 : Math.max(2, Math.round(height * reach * (0.45 + 0.55 * active)));
    const total = mins.reduce((a, b) => a + b, 0);
    let before = 0;
    const edges = mins.map((m) => Math.round((dots * (before += m)) / (total || 1)));
    return { broke, edges };
  });

  return Array.from({ length: HOURS }, (_, h) => ({
    // Colour, then a gap, then the baseline the day stands on.
    rows: plot(perHour, height + 2, (x, y) => {
      const col = columns[h * perHour + x];
      if (y === height + 1) return col.broke ? "c" : undefined;
      const k = height - 1 - y;
      if (k < 0) return undefined;
      const i = col.edges.findIndex((edge) => k < edge);
      return i < 0 ? undefined : stacks[i].ink;
    }),
    base: plot(perHour, height + 2, (_, y) => (y === height + 1 ? "c" : undefined)),
  }));
}

const fine = buildDay(108, 22);
const coarse = buildDay(54, 18);

/** What an hour of the sample day held, in a sentence. */
function describe(hour: number) {
  const from = hour * 60;
  const inHour = sampleDay.segments
    .map((s) => ({ ...s, mins: Math.max(0, Math.min(s.end, from + 60) - Math.max(s.start, from)) }))
    .filter((s) => s.mins > 0);
  const apps = new Map<string, number>();
  for (const s of inHour) apps.set(s.app, (apps.get(s.app) ?? 0) + s.mins);
  const used = [...apps].sort((a, b) => b[1] - a[1]).map(([app]) => app).slice(0, 2);
  const breaks = sampleDay.breaks.filter((b) => b >= from && b < from + 60).length;
  const same = hour < 12 === hour + 1 < 12;
  const range = same ? `${formatHour(hour, false)} to ${formatHour(hour + 1)}` : `${formatHour(hour)} to ${formatHour(hour + 1)}`;
  const minutes = inHour.reduce((sum, s) => sum + s.mins, 0);
  const label = categories[inHour.toSorted((a, b) => b.mins - a.mins)[0]?.category ?? "other"].label;
  return `${range}: ${formatMinutes(minutes)} of ${label.toLowerCase()} in ${used.join(" and ")}, ${breaks === 0 ? "no breaks" : breaks === 1 ? "1 break" : `${breaks} breaks`}.`;
}

const hours = Array.from({ length: HOURS }, (_, h) => describe(FIRST + h));
const summary = `A sample day: ${formatMinutes(focusMinutes(sampleDay))} of focus and ${sampleDay.breaks.length} breaks.`;

const legend = [...stacks.map((s) => ({ ink: s.ink, label: s.label })), { ink: "c", label: "Breaks" }];
const ticks = [
  { at: 0, label: formatHour(9) },
  { at: 1 / 3, label: formatHour(12) },
  { at: 2 / 3, label: formatHour(15) },
];

function Picture({ day, hour, className }: { day: typeof fine; hour: number | null; className: string }) {
  const perHour = day[0].rows[0].length;
  const rows = day[0].rows.length;
  return (
    <svg viewBox={`0 0 ${perHour * HOURS} ${rows}`} aria-hidden className={cn("h-auto w-full overflow-visible", className)}>
      {day.map((d, h) => (
        <g key={h} className="transition-opacity duration-300" opacity={hour === null || hour === h ? 1 : 0.3}>
          <g opacity=".22">
            <Dots rows={d.base} x={h * perHour} size={0.5} />
          </g>
          <Dots rows={d.rows} x={h * perHour} size={0.76} />
        </g>
      ))}
    </svg>
  );
}

export function DayCard() {
  const card = useRef<HTMLElement>(null);
  // Drawn from the start, and only held back if it's still below the screen when the page comes alive.
  const [held, setHeld] = useState(false);
  const [hour, setHour] = useState<number | null>(null);

  useEffect(() => {
    const el = card.current;
    if (!el || el.getBoundingClientRect().top < window.innerHeight) return;
    setHeld(true);
    const watch = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) return;
        setHeld(false);
        watch.disconnect();
      },
      { threshold: 0.4 },
    );
    watch.observe(el);
    return () => watch.disconnect();
  }, []);

  return (
    <article ref={card} className="grid overflow-hidden rounded-[10px] bg-ink text-cream lg:grid-cols-[minmax(0,1fr)_minmax(0,2.1fr)] lg:col-span-12">
      <div className="p-6 pt-8 lg:flex lg:flex-col lg:justify-center lg:p-10">
        <h3 className="display text-[clamp(28px,2.25vw,36px)] leading-[1.05] tracking-[-0.035em]">See where the day went</h3>
        <p className="mt-3 max-w-[34em] soft text-[17px] leading-[1.42]">
          Your focus, your breaks and the apps in between, quietly kept as you go.
        </p>
      </div>

      <div className="px-6 pb-7 lg:py-10 lg:pr-10 lg:pl-2" onPointerLeave={() => setHour(null)}>
        <div
          className="relative transition-[clip-path] duration-[1500ms] ease-[cubic-bezier(.45,0,.2,1)] motion-reduce:transition-none motion-reduce:[clip-path:none!important]"
          style={{ clipPath: held ? "inset(0 100% 0 0)" : "inset(0)" }}
        >
          <Picture day={fine} hour={hour} className="hidden sm:block" />
          <Picture day={coarse} hour={hour} className="sm:hidden" />
          <div className="absolute inset-0 grid" style={{ gridTemplateColumns: `repeat(${HOURS}, 1fr)` }}>
            {hours.map((text, h) => (
              <button
                key={h}
                type="button"
                aria-label={text}
                onPointerEnter={(e) => e.pointerType === "mouse" && setHour(h)}
                onFocus={() => setHour(h)}
                onBlur={() => setHour(null)}
                onClick={() => setHour((now) => (now === h ? null : h))}
                className="rounded-[6px] outline-none focus-visible:ring-2 focus-visible:ring-cream/80 focus-visible:ring-inset"
              />
            ))}
          </div>
        </div>

        <div className="relative mt-3 h-6 text-[15px] text-cream/70" aria-hidden>
          {ticks.map((t) => (
            <span key={t.label} className="absolute top-0" style={{ left: `${t.at * 100}%` }}>
              {t.label}
            </span>
          ))}
          <span className="absolute top-0 right-0">{formatHour(18)}</span>
        </div>

        <ul className="mt-4 flex flex-wrap gap-x-5 gap-y-2 text-[15.5px]">
          {legend.map((l) => (
            <li key={l.label} className="flex items-center gap-2">
              <span className={cn("rounded-full", l.label === "Breaks" ? "size-[5px]" : "size-[9px]")} style={{ background: `var(--dot-${l.ink})` }} />
              {l.label}
            </li>
          ))}
        </ul>
        {/* All the lines share one place, as tall as the longest, so nothing moves when they change. */}
        <div className="mt-3 grid text-[15.5px] leading-[1.45] text-cream/75">
          {[summary, ...hours].map((text, i) => {
            const shown = i === (hour === null ? 0 : hour + 1);
            return (
              <p key={text} aria-hidden={!shown} className={cn("col-start-1 row-start-1 transition-opacity duration-200", shown ? "opacity-100" : "opacity-0")}>
                {text}
              </p>
            );
          })}
        </div>
      </div>
    </article>
  );
}
