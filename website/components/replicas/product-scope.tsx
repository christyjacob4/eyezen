import { cn } from "@/lib/utils";

/**
 * Wraps the real app's screens (panel, break screen, dashboard) inside a look,
 * so they keep the app's own type and colours whatever surrounds them. The app
 * looks like the app; everything around it belongs to the look.
 */
export function ProductScope({ dark = false, className, children }: { dark?: boolean; className?: string; children: React.ReactNode }) {
  return (
    <div
      className={cn("font-sans text-[16px] leading-normal font-normal tracking-normal text-foreground normal-case not-italic", dark && "dark", className)}
      style={{ fontVariationSettings: "normal", wordSpacing: "normal" }}
    >
      {children}
    </div>
  );
}
