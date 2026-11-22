"use client";

import { useId, useState } from "react";
import { motion } from "motion/react";
import { Copy01Icon, Download01Icon, Share08Icon } from "@hugeicons/core-free-icons";
import { useReveal } from "@/components/motion/reveal";
import { FocusCard, type FocusCardFormat, type FocusCardTheme } from "@/components/replicas/focus-card";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { Section, SectionHeader } from "@/components/ui/section";
import { cn } from "@/lib/utils";

const formats = [
  { id: "wide", label: "Wide", size: "1200 × 630" },
  { id: "square", label: "Square", size: "1080 × 1080" },
] as const;

const themes = [
  { id: "dark", label: "Dark" },
  { id: "light", label: "Light" },
] as const;

/**
 * A replica of the app's "Share your day" sheet. The Wide/Square and
 * Dark/Light toggles work; the action buttons are part of the picture.
 */
export function ShareCard() {
  const [format, setFormat] = useState<FocusCardFormat>("wide");
  const [theme, setTheme] = useState<FocusCardTheme>("dark");
  const { ref } = useReveal<HTMLDivElement>();
  const size = formats.find((f) => f.id === format)!.size;

  return (
    <Section id="share" labelledBy="share-title" className="relative overflow-hidden border-t border-border">
      <SectionHeader
        id="share-title"
        title="Your day, in one picture"
        description={
          <>
            Click <span className="text-foreground">Share</span> on the Today page and Eyezen draws this card: your
            focus, breaks, rhythm and top apps. Copy the image, save it as a PNG, or send it through the macOS share
            menu.
          </>
        }
      />

      <div ref={ref} className="mt-12 overflow-hidden rounded-[20px] border border-border bg-surface shadow-float">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-border px-4 py-3 sm:px-5">
          <p className="text-[14px] font-medium text-foreground">Share your day</p>
          <div className="flex flex-wrap gap-2">
            <Segmented label="Card size" options={formats} value={format} onChange={setFormat} />
            <Segmented label="Card appearance" options={themes} value={theme} onChange={setTheme} />
          </div>
        </div>

        <div className="relative isolate bg-surface-2/60 p-4 sm:p-8">
          {/* A soft halo so the card sits on the sheet rather than in a hole. */}
          <div
            aria-hidden
            className="pointer-events-none absolute inset-0 -z-10 bg-[radial-gradient(50%_60%_at_50%_50%,rgb(34_197_94/0.14),transparent_70%)] dark:bg-[radial-gradient(50%_60%_at_50%_50%,rgb(34_197_94/0.2),transparent_70%)]"
          />
          <div
            className={cn(
              "mx-auto rounded-[26px] transition-[max-width] duration-500 ease-[cubic-bezier(0.22,1,0.36,1)]",
              format === "square" ? "max-w-[540px]" : "max-w-[920px]",
              theme === "dark"
                ? "shadow-[0_40px_80px_-32px_rgb(7_11_9/0.55)] dark:shadow-[0_40px_90px_-30px_rgb(0_0_0/0.9)]"
                : "shadow-[0_30px_70px_-30px_rgb(7_11_9/0.35)]",
            )}
          >
            <FocusCard key={`${format}-${theme}`} format={format} theme={theme} />
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border px-4 py-3 sm:px-5">
          <p className="tabular text-[12.5px] text-muted-foreground">{size} PNG · Sample data</p>
          <div className="flex flex-wrap gap-1.5" aria-hidden>
            <SheetButton icon={Copy01Icon}>Copy Image</SheetButton>
            <SheetButton icon={Download01Icon}>Save…</SheetButton>
            <SheetButton icon={Share08Icon} primary>
              Share…
            </SheetButton>
          </div>
        </div>
      </div>

      <div className="mt-6 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <p className="max-w-[60ch] text-[14px] leading-relaxed text-muted-foreground text-pretty">
          The card is made on your Mac from your own history. Nothing is uploaded; you choose where it goes.
        </p>
        <Button asChild variant="secondary" size="sm" className="self-start sm:self-auto">
          <a href="/opengraph-image" download="eyezen-focus-card-sample.png">
            <Icon icon={Download01Icon} size={15} />
            Download the sample card
          </a>
        </Button>
      </div>
    </Section>
  );
}

function Segmented<T extends string>({
  label,
  options,
  value,
  onChange,
}: {
  label: string;
  options: readonly { id: T; label: string }[];
  value: T;
  onChange: (value: T) => void;
}) {
  const groupId = useId();
  return (
    <div role="group" aria-label={label} className="inline-flex rounded-[9px] border border-border bg-surface-2 p-0.5">
      {options.map((o) => {
        const selected = o.id === value;
        return (
          <button
            key={o.id}
            type="button"
            aria-pressed={selected}
            onClick={() => onChange(o.id)}
            className={cn(
              "relative h-7 rounded-[7px] px-3 text-[12.5px] transition-colors",
              selected ? "text-foreground" : "text-muted-foreground hover:text-foreground",
            )}
          >
            {selected && (
              <motion.span
                layoutId={`${groupId}-pill`}
                className="absolute inset-0 rounded-[7px] border border-border bg-surface shadow-block"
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

/** A button from the app's sheet, drawn as part of the replica (not interactive here). */
function SheetButton({ icon, primary, children }: { icon: typeof Copy01Icon; primary?: boolean; children: React.ReactNode }) {
  return (
    <span
      className={cn(
        "inline-flex h-8 items-center gap-1.5 rounded-[8px] px-3 text-[12.5px] select-none",
        primary ? "bg-primary-ink text-primary-foreground" : "border border-border bg-surface text-foreground",
      )}
    >
      <Icon icon={icon} size={14} />
      {children}
    </span>
  );
}
