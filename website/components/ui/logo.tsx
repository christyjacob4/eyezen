"use client";

import { AppIconArt, Mark } from "@/components/brand/art";
import { useBrand } from "@/components/brand/brand-provider";
import { IconTile } from "@/components/home/mark";
import { wordmarkFor } from "@/lib/brand/directions";
import { cn } from "@/lib/utils";

/**
 * The Eyezen mark at the size the caller gives (24px by default). The brand
 * lab can swap in a candidate, shown as its app icon or as the flat mark.
 */
export function LogoMark({ className }: { className?: string }) {
  const { selection } = useBrand();
  const { icon, logoStyle } = selection;
  if (icon === "current" && logoStyle === "tile") return <IconTile rows={5} className={cn("size-6", className)} />;
  return (
    <span aria-hidden className={cn("relative inline-block size-6 shrink-0", className)}>
      {logoStyle === "mark" ? (
        <Mark
          id={icon}
          color="var(--foreground)"
          accent="var(--primary)"
          className="absolute"
          // The other marks sit small in their box; today's fills it.
          style={
            icon === "current"
              ? { inset: 0, width: "100%", height: "100%" }
              : { inset: "-8%", width: "116%", height: "116%" }
          }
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
