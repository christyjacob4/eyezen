import { cn } from "@/lib/utils";

/** The Eyezen mark: a break-timer ring around a pupil. */
export function LogoMark({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 512 512" aria-hidden className={cn("size-6", className)}>
      <defs>
        <linearGradient id="eyezen-mark" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#22C55E" />
          <stop offset="1" stopColor="#15803D" />
        </linearGradient>
      </defs>
      <rect x="16" y="16" width="480" height="480" rx="120" fill="url(#eyezen-mark)" />
      <circle cx="256" cy="256" r="124" fill="none" stroke="#fff" strokeOpacity="0.28" strokeWidth="40" />
      <circle
        cx="256"
        cy="256"
        r="124"
        fill="none"
        stroke="#fff"
        strokeWidth="40"
        strokeLinecap="round"
        strokeDasharray="584 779"
        transform="rotate(-90 256 256)"
      />
      <circle cx="256" cy="256" r="46" fill="#fff" />
    </svg>
  );
}

export function Logo({ className }: { className?: string }) {
  return (
    <span className={cn("inline-flex items-center gap-2", className)}>
      <LogoMark />
      <span className="text-[15px] font-medium tracking-[-0.01em]">Eyezen</span>
    </span>
  );
}
