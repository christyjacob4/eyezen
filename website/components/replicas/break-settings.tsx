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
    <div className="divide-y divide-ink/17 rounded-[10px] bg-cream px-4 text-[13.5px] text-ink">
      <Row title="Snoozes per cycle" detail={snoozes === 0 ? "No snoozing" : `Up to ${snoozes} × 5 min`}>
        <div className="flex items-center rounded-[7px] bg-ink/9">
          <StepButton label="Fewer snoozes" icon={MinusSignIcon} onClick={() => setSnoozes((n) => Math.max(0, n - 1))} />
          <span className="app-title tabular w-6 text-center text-[18px] leading-none" aria-live="polite">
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
    <div className="flex items-center justify-between gap-3 py-3">
      <div className="min-w-0">
        <p>{title}</p>
        <p className="truncate text-[12px] text-ink/84">{detail}</p>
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
      className="grid size-7 place-items-center rounded-[7px] transition-colors hover:bg-ink/10 pointer-coarse:size-9"
    >
      <Icon icon={icon} size={12} strokeWidth={2.4} />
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
        "relative h-[18px] w-[40px] shrink-0 rounded-full transition-colors duration-200 before:absolute before:-inset-x-1 before:-inset-y-3",
        checked ? "bg-[#0c7f3e]" : "bg-ink/40",
      )}
    >
      <span className={cn("absolute top-[2px] left-[2px] h-[14px] w-[23px] rounded-full bg-white transition-transform duration-200", checked && "translate-x-[13px]")} />
    </button>
  );
}
