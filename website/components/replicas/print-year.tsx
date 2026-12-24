"use client";

import { useEffect, useRef } from "react";
import { categories, type Category, formatMinutes } from "@/lib/sample-data";
import { type DayPrint, printStrength, sampleYear, withAlpha, type YearDay } from "@/lib/sample-prints";
import { cn } from "@/lib/utils";

export type YearMode = "top" | "hours" | "breaks" | "rings";

export const yearModes: { id: YearMode; label: string; note: string }[] = [
  { id: "top", label: "What you did", note: "Each day in the colour of what you did most. Brighter days are longer days." },
  { id: "hours", label: "Hours", note: "Brighter days are longer days at the Mac." },
  { id: "breaks", label: "Breaks", note: "Brighter days had more breaks." },
  { id: "rings", label: "Rings", note: "The brightest days closed all three rings." },
];

const hues: Record<Exclude<YearMode, "top">, string> = { hours: "#22C55E", breaks: "#2DD4BF", rings: "#FB923C" };

function level(mode: YearMode, print: DayPrint) {
  if (mode === "breaks") return print.breakCount < 3 ? 1 : print.breakCount < 6 ? 2 : print.breakCount < 9 ? 3 : 4;
  if (mode === "rings") return print.ringsClosed + 1;
  const hours = print.active / 60;
  return hours < 3 ? 1 : hours < 6 ? 2 : hours < 9 ? 3 : 4;
}

function colorFor(mode: YearMode, print: DayPrint) {
  const hue = mode === "top" ? categories[print.topCategory ?? "other"].color : hues[mode];
  return withAlpha(hue, printStrength[level(mode, print)]);
}

const rows = ["Mon", "", "Wed", "", "Fri", "", "Sun"];

/** Days moved by each arrow key: a column is a week, a row is a weekday. */
const arrowSteps: Record<string, number> = { ArrowRight: 7, ArrowLeft: -7, ArrowDown: 1, ArrowUp: -1 };

/** The weekday labels stay put while the year scrolls sideways; the shadow covers the gaps between rows. */
const stickyLabel = "sticky left-0 z-10 bg-surface shadow-[0_3px_0_var(--surface),0_-3px_0_var(--surface)]";

/** The sample year: a cell a day, each collected day a button that shows its print. */
export function PrintYearCalendar({
  mode,
  selected,
  onSelect,
}: {
  mode: YearMode;
  selected: number;
  onSelect: (index: number) => void;
}) {
  const { days, months, columns, lead } = sampleYear;
  const cell = (index: number): YearDay | null => {
    const i = index - lead;
    return i >= 0 && i < days.length ? days[i] : null;
  };

  // Where the year is wider than its box (phones), open on the selected day, not on January.
  const scroller = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const box = scroller.current;
    const day = box?.querySelector<HTMLElement>('[aria-pressed="true"]');
    if (!box || !day) return;
    const left = day.getBoundingClientRect().left - box.getBoundingClientRect().left + box.scrollLeft;
    // Three quarters of the way across: the weeks before it are worth more than the empty ones after.
    box.scrollLeft = left - box.clientWidth * 0.75;
  }, []);

  // The year is one stop in the tab order; the arrow keys move between collected days.
  const onKeyDown = (event: React.KeyboardEvent<HTMLDivElement>) => {
    if (!(event.target as HTMLElement).dataset.day) return;
    const step = arrowSteps[event.key];
    let next = selected;
    if (step) {
      for (let i = selected + step; i >= 0 && i < days.length; i += step) {
        if (days[i].print) {
          next = i;
          break;
        }
      }
    } else if (event.key === "Home" || event.key === "End") {
      const collected = days.filter((d) => d.print);
      next = (event.key === "Home" ? collected[0] : collected[collected.length - 1])?.index ?? selected;
    } else {
      return;
    }
    event.preventDefault();
    if (next === selected) return;
    onSelect(next);
    event.currentTarget.querySelector<HTMLElement>(`[data-day="${next}"]`)?.focus();
  };

  return (
    <div ref={scroller} className="overflow-x-auto pb-1 [scrollbar-width:thin]">
      <div
        role="group"
        aria-label="The sample year, a button for each day collected. Arrow keys move between days."
        onKeyDown={onKeyDown}
        // A finger needs bigger days than a mouse does, so touch screens get a wider, scrolling year.
        className="grid min-w-[640px] gap-[3px] pointer-coarse:min-w-[1300px]"
        style={{ gridTemplateColumns: `28px repeat(${columns}, minmax(0, 1fr))` }}
      >
        <span aria-hidden className={stickyLabel} />
        {Array.from({ length: columns }, (_, column) => (
          <span key={column} aria-hidden className="h-4 overflow-visible text-[11px] whitespace-nowrap text-muted-foreground">
            {months.find((m) => m.column === column)?.label ?? ""}
          </span>
        ))}
        {rows.map((label, row) => (
          <Row key={row} label={label}>
            {Array.from({ length: columns }, (_, column) => {
              const day = cell(column * 7 + row);
              if (!day) return <span key={column} aria-hidden />;
              if (day.future) {
                return <span key={column} aria-hidden className="aspect-square rounded-[3px] ring-1 ring-border ring-inset" />;
              }
              if (!day.print) {
                return <span key={column} aria-hidden title={`${day.label}: a day off`} className="aspect-square rounded-[3px] bg-foreground/[0.07]" />;
              }
              const isSelected = day.index === selected;
              const description = `${day.label}: ${formatMinutes(Math.round(day.print.active))} active${
                day.print.topCategory ? `, mostly ${categories[day.print.topCategory].label.toLowerCase()}` : ""
              }, ${day.print.breakCount} breaks, ${day.print.ringsClosed} of 3 rings`;
              return (
                <button
                  key={column}
                  type="button"
                  data-day={day.index}
                  tabIndex={isSelected ? 0 : -1}
                  onClick={() => onSelect(day.index)}
                  aria-label={description}
                  aria-pressed={isSelected}
                  title={description}
                  className={cn(
                    "aspect-square rounded-[3px] bg-foreground/[0.07] outline-offset-1 transition-transform hover:scale-125 focus-visible:outline-2 focus-visible:outline-primary",
                    isSelected && "outline-2 outline-foreground",
                  )}
                  style={{ backgroundImage: `linear-gradient(${colorFor(mode, day.print)}, ${colorFor(mode, day.print)})` }}
                />
              );
            })}
          </Row>
        ))}
      </div>
    </div>
  );
}

function Row({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <>
      <span aria-hidden className={cn(stickyLabel, "flex items-center text-[11px] text-muted-foreground")}>
        {label}
      </span>
      {children}
    </>
  );
}

/** The key under the calendar: the categories, or a scale from less to more. */
export function PrintYearLegend({ mode }: { mode: YearMode }) {
  const note = yearModes.find((m) => m.id === mode)!.note;
  const counts = new Map<Category, number>();
  for (const day of sampleYear.days) {
    const top = day.print?.topCategory;
    if (top) counts.set(top, (counts.get(top) ?? 0) + 1);
  }
  const top = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 5).map(([c]) => c);
  return (
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2 text-[12.5px] text-muted-foreground">
      {mode === "top" ? (
        top.map((c) => (
          <span key={c} className="inline-flex items-center gap-1.5">
            <span className="size-2.5 rounded-[3px]" style={{ backgroundColor: categories[c].color }} />
            {categories[c].label}
          </span>
        ))
      ) : (
        <span className="inline-flex items-center gap-1.5">
          Less
          {printStrength.map((s, i) => (
            <span
              key={i}
              className="size-2.5 rounded-[3px] bg-foreground/[0.07]"
              style={{ backgroundImage: i ? `linear-gradient(${withAlpha(hues[mode], s)}, ${withAlpha(hues[mode], s)})` : undefined }}
            />
          ))}
          More
        </span>
      )}
      <span className="text-muted-foreground/80">{note}</span>
    </div>
  );
}
