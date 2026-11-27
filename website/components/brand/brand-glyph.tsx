"use client";

import { Mark } from "@/components/brand/art";
import { useBrand } from "@/components/brand/brand-provider";

/** The menu bar item's glyph in the replicas: today's eye, or the lab's mark. */
export function BrandGlyph({ size, className, fallback }: { size: number; className?: string; fallback: React.ReactNode }) {
  const { selection } = useBrand();
  if (selection.icon === "current") return <>{fallback}</>;
  return <Mark id={selection.icon} size={size + 2} className={className} />;
}
