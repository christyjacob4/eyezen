import { cn } from "@/lib/utils";

/** The Eyezen mark, flat: a break timer's ring round a pupil. */
export function Mark({ className, plain = false }: { className?: string; plain?: boolean }) {
  return (
    <svg viewBox="0 0 48 48" aria-hidden className={cn("size-8 shrink-0", className)}>
      {!plain && <rect width="48" height="48" rx="8" fill="var(--leaf)" />}
      <circle cx="24" cy="24" r="13" fill="none" stroke="var(--ink)" strokeOpacity=".28" strokeWidth="5" />
      <circle
        cx="24"
        cy="24"
        r="13"
        fill="none"
        stroke="var(--ink)"
        strokeWidth="5"
        strokeLinecap="round"
        strokeDasharray="61.2 81.7"
        transform="rotate(-90 24 24)"
      />
      <circle cx="24" cy="24" r="4.8" fill={plain ? "var(--sun)" : "var(--ink)"} />
    </svg>
  );
}

export function Wordmark({ className }: { className?: string }) {
  return (
    <span className={cn("inline-flex items-center gap-2.5", className)}>
      <Mark />
      <span className="display translate-y-[2px] text-[26px] leading-none tracking-[-0.03em]">Eyezen</span>
    </span>
  );
}
