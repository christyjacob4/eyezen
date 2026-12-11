"use client";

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

  return (
    <div className="overflow-x-auto pb-1 [scrollbar-width:thin]">
      <div
        className="grid min-w-[640px] gap-[3px]"
        style={{ gridTemplateColumns: `28px repeat(${columns}, minmax(0, 1fr))` }}
      >
        <span aria-hidden />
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
      <span aria-hidden className="self-center text-[11px] text-muted-foreground">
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
