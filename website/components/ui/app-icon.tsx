"use client";

import Image from "next/image";
import { AppIconArt } from "@/components/brand/art";
import { useBrand } from "@/components/brand/brand-provider";
import appIcon from "@/public/app-icon.png";
import { cn } from "@/lib/utils";

/**
 * The real Eyezen app icon (cream lines loosening into dots on an ink tile),
 * as the app draws it on the cards it exports. Copied from the app's asset
 * catalog.
 * The brand lab can swap in a candidate icon.
 */
export function AppIcon({ className, sizes = "64px" }: { className?: string; sizes?: string }) {
  const { selection } = useBrand();
  if (selection.icon !== "current") {
    return <AppIconArt id={selection.icon} size={64} className={cn("size-12 shrink-0 select-none", className)} />;
  }
  return <Image src={appIcon} alt="" aria-hidden sizes={sizes} className={cn("size-12 shrink-0 select-none", className)} />;
}
