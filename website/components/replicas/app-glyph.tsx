import {
  BubbleChatIcon,
  CodeIcon,
  CompassIcon,
  GlobeIcon,
  Note01Icon,
  PenTool03Icon,
  TerminalIcon,
} from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";
import { Icon } from "@/components/ui/icon";
import { cn } from "@/lib/utils";

/**
 * Generic stand-ins for app icons. Deliberately not the real logos: the
 * replicas illustrate the UI, they don't reproduce other apps' branding.
 */
const glyphs = {
  xcode: { icon: CodeIcon, className: "bg-[#2f7cf6] text-white" },
  chrome: { icon: GlobeIcon, className: "bg-[#f4b400] text-[#3b2a00]" },
  safari: { icon: CompassIcon, className: "bg-[#1a9bf0] text-white" },
  ghostty: { icon: TerminalIcon, className: "bg-[#26231f] text-[#e7e5e4] ring-1 ring-inset ring-white/10" },
  slack: { icon: BubbleChatIcon, className: "bg-[#6d3a83] text-white" },
  figma: { icon: PenTool03Icon, className: "bg-[#e9622f] text-white" },
  notion: { icon: Note01Icon, className: "bg-white text-[#1c1917] ring-1 ring-inset ring-black/10" },
} satisfies Record<string, { icon: IconSvgElement; className: string }>;

export type AppName = keyof typeof glyphs;

/** `size` in pixels, or any CSS length (say, card units), with the glyph at 60% of it. */
export function AppGlyph({ app, size = 22, className }: { app: AppName; size?: number | string; className?: string }) {
  const glyph = glyphs[app];
  const fixed = typeof size === "number";
  return (
    <span
      className={cn("grid shrink-0 place-items-center rounded-[6px]", glyph.className, className)}
      style={{ width: size, height: size }}
      aria-hidden
    >
      <Icon
        icon={glyph.icon}
        size={fixed ? Math.round(size * 0.6) : 0}
        strokeWidth={1.8}
        className={fixed ? undefined : "h-[60%] w-[60%]"}
      />
    </span>
  );
}
