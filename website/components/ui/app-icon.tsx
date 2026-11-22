import Image from "next/image";
import appIcon from "@/public/app-icon.png";
import { cn } from "@/lib/utils";

/**
 * The real Eyezen app icon (the green squircle with an eye), as the app
 * draws it on the cards it exports. Copied from the app's asset catalog.
 * The site's own logo stays the ring mark in components/ui/logo.tsx.
 */
export function AppIcon({ className, sizes = "64px" }: { className?: string; sizes?: string }) {
  return <Image src={appIcon} alt="" aria-hidden sizes={sizes} className={cn("size-12 shrink-0 select-none", className)} />;
}
