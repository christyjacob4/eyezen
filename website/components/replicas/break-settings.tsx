"use client";

import { useState } from "react";
import { MinusSignIcon, PlusSignIcon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { cn } from "@/lib/utils";

/** A slice of Eyezen's break settings, interactive for illustration. */
export function BreakSettings() {
  const [snoozes, setSnoozes] = useState(2);
  const [strict, setStrict] = useState(false);
  const [longBreaks, setLongBreaks] = useState(true);

  return (
    <div className="divide-y divide-border rounded-[12px] border border-border bg-surface text-[13px]">
      <Row title="Snoozes per cycle" detail={snoozes === 0 ? "No snoozing" : `Up to ${snoozes} × 5 min`}>
        <div className="flex items-center rounded-[8px] border border-border">
          <StepButton label="Fewer snoozes" icon={MinusSignIcon} onClick={() => setSnoozes((n) => Math.max(0, n - 1))} />
          <span className="tabular w-7 text-center font-mono text-[12.5px]" aria-live="polite">
            {snoozes}
          </span>
          <StepButton label="More snoozes" icon={PlusSignIcon} onClick={() => setSnoozes((n) => Math.min(5, n + 1))} />
        </div>
      </Row>
      <Row title="Long breaks" detail="Stretch, hydrate or walk">
        <Switch label="Long breaks" checked={longBreaks} onChange={setLongBreaks} />
      </Row>
      <Row title="Strict mode" detail={strict ? "Skip is hidden during breaks" : "Breaks can be skipped"}>
        <Switch label="Strict mode" checked={strict} onChange={setStrict} />
      </Row>
    </div>
  );
}

function Row({ title, detail, children }: { title: string; detail: string; children: React.ReactNode }) {
  return (
    <div className="flex items-center justify-between gap-3 px-3.5 py-3">
      <div className="min-w-0">
        <p className="text-foreground">{title}</p>
        <p className="truncate text-[12px] text-muted-foreground">{detail}</p>
      </div>
      {children}
    </div>
  );
}

function StepButton({ label, icon, onClick }: { label: string; icon: typeof PlusSignIcon; onClick: () => void }) {
  return (
    <button
      type="button"
      aria-label={label}
      onClick={onClick}
      className="grid size-7 place-items-center text-muted-foreground transition-colors hover:text-foreground pointer-coarse:size-9"
    >
      <Icon icon={icon} size={12} strokeWidth={2} />
    </button>
  );
}

function Switch({ label, checked, onChange }: { label: string; checked: boolean; onChange: (v: boolean) => void }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      onClick={() => onChange(!checked)}
      className={cn(
        // The pseudo-element widens the touch area without changing how the switch looks.
        "relative h-[22px] w-[38px] shrink-0 rounded-full transition-colors duration-200 before:absolute before:-inset-x-1 before:-inset-y-2.5",
        checked ? "bg-primary" : "bg-surface-3 ring-1 ring-border ring-inset",
      )}
    >
      <span
        className={cn(
          "absolute top-[2px] left-[2px] size-[18px] rounded-full bg-white shadow-[0_1px_2px_rgb(0_0_0/0.2)] transition-transform duration-200",
          checked && "translate-x-4",
        )}
      />
    </button>
  );
}
