"use client";

import { useId, useState } from "react";
import { motion } from "motion/react";
import { Copy01Icon, Download01Icon, Share08Icon } from "@hugeicons/core-free-icons";
import { DayPrintCard } from "./day-print";
import { FocusCard, type FocusCardFormat, type FocusCardTheme } from "./focus-card";
import { PrintYearCalendar, PrintYearLegend, type YearMode, yearModes } from "./print-year";
import { Icon } from "@/components/ui/icon";
import { sampleYear } from "@/lib/sample-prints";
import { cn } from "@/lib/utils";

const kinds = [
  { id: "print", label: "Day print" },
  { id: "focus", label: "Focus" },
] as const;

type CardKind = (typeof kinds)[number]["id"];

const formats = [
  { id: "wide", label: "Wide", size: "1200 × 630" },
  { id: "square", label: "Square", size: "1080 × 1080" },
] as const;

const themes = [
  { id: "dark", label: "Dark" },
  { id: "light", label: "Light" },
] as const;

type Share = ReturnType<typeof useShare>;

/** The day, card, size and theme that Your Year and the share sheet have in common. */
export function useShare() {
  const [kind, setKind] = useState<CardKind>("print");
  const [format, setFormat] = useState<FocusCardFormat>("wide");
  const [theme, setTheme] = useState<FocusCardTheme>("dark");
  const [mode, setMode] = useState<YearMode>("top");
  const [selected, setSelected] = useState(sampleYear.sample);
  const size = formats.find((f) => f.id === format)!.size;
  const day = sampleYear.days[selected];

  // The Focus card replica only knows the sample Sunday, so choosing it goes back to that day.
  const chooseKind = (next: CardKind) => {
    setKind(next);
    if (next === "focus") setSelected(sampleYear.sample);
  };
  const pickDay = (index: number) => {
    setSelected(index);
    setKind("print");
  };

  return { kind, chooseKind, format, setFormat, theme, setTheme, mode, setMode, selected, pickDay, size, day };
}

/** The sample year from the app's Your Year page. Picking a day shows its print on the share sheet. */
export function YourYear({ share }: { share: Share }) {
  const { mode, setMode, selected, pickDay } = share;
  return (
    <div className="rounded-[12px] bg-ink p-4 text-cream sm:p-6">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <p className="app-title text-[32px] leading-none">Your Year</p>
          <p className="mt-1.5 text-[13px] text-cream/84">Pick a day to see its print. Sample data.</p>
        </div>
        <Segmented dark label="Colour days by" options={yearModes} value={mode} onChange={setMode} />
      </div>
      <div className="mt-5">
        <PrintYearCalendar mode={mode} selected={selected} onSelect={pickDay} />
      </div>
      <div className="mt-4">
        <PrintYearLegend mode={mode} />
      </div>
      <dl className="mt-5 grid grid-cols-2 gap-x-6 gap-y-4 border-t border-cream/17 pt-5 sm:grid-cols-4">
        <YearStat value={String(sampleYear.collected)} label="Days collected" />
        <YearStat value={Math.round(sampleYear.active / 60).toLocaleString("en-US")} label="Hours at the Mac" />
        <YearStat value={`${sampleYear.longestStreak} days`} label="Longest streak" />
        <YearStat
          value={sampleYear.topApps[0].app}
          label={`Most used, ${Math.round(sampleYear.topApps[0].total / 60).toLocaleString("en-US")} hours`}
        />
      </dl>
    </div>
  );
}

/**
 * A replica of the app's "Share your day" sheet. The card, size and theme
 * toggles work; the action buttons are part of the picture.
 */
export function ShareSheet({ share }: { share: Share }) {
  const { kind, chooseKind, format, setFormat, theme, setTheme, size, day } = share;
  return (
    <div className="overflow-hidden rounded-[12px] bg-cream text-ink shadow-[0_0_0_1px_rgb(23_33_28/0.14)]">
      <div className="flex flex-wrap items-center justify-between gap-3 px-4 pt-4 sm:px-6 sm:pt-5">
        <p className="app-title text-[25px] leading-none">Share your day</p>
        <div className="flex flex-wrap gap-2">
          <Segmented label="Card" options={kinds} value={kind} onChange={chooseKind} />
          <Segmented label="Card size" options={formats} value={format} onChange={setFormat} />
          <Segmented label="Card appearance" options={themes} value={theme} onChange={setTheme} />
        </div>
      </div>

      <div className="p-4 sm:p-6">
        <div
          className={cn(
            "mx-auto rounded-[10px] transition-[max-width] duration-500 ease-[cubic-bezier(0.22,1,0.36,1)]",
            format === "square" ? "max-w-[540px]" : "max-w-[920px]",
            theme === "light" && "shadow-[0_0_0_1px_rgb(23_33_28/0.14)]",
          )}
        >
          {kind === "print" && day.print ? (
            <DayPrintCard print={day.print} date={day.label} number={day.number} format={format} theme={theme} />
          ) : (
            <FocusCard key={`${format}-${theme}`} format={format} theme={theme} />
          )}
        </div>
      </div>

      <div className="flex flex-wrap items-center justify-between gap-3 px-4 pb-4 sm:px-6 sm:pb-5">
        <p className="tabular text-[12.5px] text-ink/84">
          {size} PNG · Sample data{kind === "print" ? `, ${day.label}` : ""}
        </p>
        <div className="flex flex-wrap gap-1.5" aria-hidden>
          <SheetButton icon={Copy01Icon}>Copy Image</SheetButton>
          <SheetButton icon={Download01Icon}>Save…</SheetButton>
          <SheetButton icon={Share08Icon} primary>
            Share…
          </SheetButton>
        </div>
      </div>
    </div>
  );
}

function Segmented<T extends string>({
  label,
  options,
  value,
  onChange,
  dark = false,
}: {
  label: string;
  options: readonly { id: T; label: string }[];
  value: T;
  onChange: (value: T) => void;
  /** On the app's dark displays the chosen one is green; elsewhere it's ink. */
  dark?: boolean;
}) {
  const groupId = useId();
  return (
    <div role="group" aria-label={label} className={cn("inline-flex rounded-[8px] p-0.5", dark ? "bg-cream/10" : "bg-ink/9")}>
      {options.map((o) => {
        const selected = o.id === value;
        return (
          <button
            key={o.id}
            type="button"
            aria-pressed={selected}
            onClick={() => onChange(o.id)}
            className={cn(
              "relative h-7 rounded-[6px] px-3 text-[12.5px] font-medium transition-colors pointer-coarse:h-9",
              selected ? (dark ? "text-ink" : "text-cream") : "opacity-84 hover:opacity-100",
            )}
          >
            {selected && (
              <motion.span
                layoutId={`${groupId}-pill`}
                className={cn("absolute inset-0 rounded-[6px]", dark ? "bg-leaf" : "bg-ink")}
                transition={{ type: "spring", bounce: 0.15, duration: 0.4 }}
              />
            )}
            <span className="relative">{o.label}</span>
          </button>
        );
      })}
    </div>
  );
}

function YearStat({ value, label }: { value: string; label: string }) {
  return (
    <div className="flex flex-col-reverse gap-0.5">
      <dt className="text-[12.5px] text-cream/84">{label}</dt>
      <dd className="app-title tabular truncate text-[30px] leading-tight">{value}</dd>
    </div>
  );
}

/** A button from the app's sheet, drawn as part of the replica (not interactive here). */
function SheetButton({ icon, primary, children }: { icon: typeof Copy01Icon; primary?: boolean; children: React.ReactNode }) {
  return (
    <span
      className={cn(
        "inline-flex h-8 items-center gap-1.5 rounded-[6px] px-3 text-[12.5px] font-medium select-none",
        primary ? "bg-ink text-cream" : "bg-ink/9",
      )}
    >
      <Icon icon={icon} size={14} />
      {children}
    </span>
  );
}
