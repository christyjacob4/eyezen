"use client";

import { AppIconArt, Mark } from "@/components/brand/art";
import { useBrand } from "@/components/brand/brand-provider";
import { wordmarkFor } from "@/lib/brand/directions";
import { cn } from "@/lib/utils";

/** Today's mark: a break-timer ring around a pupil on a green tile. */
function TodayMark({ className }: { className?: string }) {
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

/**
 * The Eyezen mark at the size the caller gives (24px by default). The brand
 * lab can swap in a candidate, shown as its app icon or as the flat mark.
 */
export function LogoMark({ className }: { className?: string }) {
  const { selection } = useBrand();
  const { icon, logoStyle } = selection;
  if (icon === "current" && logoStyle === "tile") return <TodayMark className={className} />;
  return (
    <span aria-hidden className={cn("relative inline-block size-6 shrink-0", className)}>
      {logoStyle === "mark" ? (
        <Mark
          id={icon === "current" ? "ring" : icon}
          color="var(--foreground)"
          accent="var(--primary)"
          className="absolute"
          style={{ inset: "-8%", width: "116%", height: "116%" }}
        />
      ) : (
        // The icon body is 824 of 1024 units; scale it up so the tile fills the box.
        <AppIconArt id={icon} className="absolute" style={{ inset: "-12.1%", width: "124.3%", height: "124.3%" }} />
      )}
    </span>
  );
}

export function Logo({ className }: { className?: string }) {
  const { selection } = useBrand();
  const wordmark = wordmarkFor(selection);
  return (
    <span className={cn("inline-flex items-center gap-2", className)}>
      <LogoMark />
      <span
        className={cn("text-[15px] font-medium tracking-[-0.01em]", selection.display !== "geist" && "brand-display")}
        style={selection.direction === "current" ? undefined : { fontWeight: wordmark.weight, letterSpacing: wordmark.tracking }}
      >
        {wordmark.text}
      </span>
    </span>
  );
}
