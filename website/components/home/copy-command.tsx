"use client";

import { useEffect, useRef, useState } from "react";
import { Copy01Icon, Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

/** The address is the part to read, so what's around it is quieter. */
const [, before, address, after] = site.install.match(/^(.*?)(https:\S+)(.*)$/)!;

/**
 * The one-line install, for Terminal, and the only way to get Eyezen for now: the line in a dark field, and a button
 * at its end. A press anywhere on it copies, so all of it answers the pointer.
 */
export function CopyCommand({ wide = false, className }: { wide?: boolean; className?: string }) {
  const [copied, setCopied] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  useEffect(() => () => clearTimeout(timer.current), []);

  async function copy() {
    try {
      await navigator.clipboard.writeText(site.install);
    } catch {
      return; // No clipboard here (an insecure page, say). The command is still there to select.
    }
    setCopied(true);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setCopied(false), 1800);
  }

  return (
    <button
      type="button"
      onClick={copy}
      className={cn(
        "group inline-flex max-w-full cursor-pointer items-center justify-between gap-4 rounded-[11px] bg-ink p-[7px] pl-4 text-left text-cream ring-1 ring-cream/22 transition-shadow duration-200 ring-inset hover:ring-cream/50 sm:gap-7 sm:pl-5",
        wide && "flex w-full",
        className,
      )}
    >
      <code className="min-w-0 font-mono text-[clamp(12px,3.6vw,15px)] leading-[1.5] tracking-normal text-cream/62">
        <span className="sr-only">Copy the install command: </span>
        {before}
        <span className="text-cream">{address}</span>
        {after}
      </code>
      <span
        aria-hidden
        className={cn(
          "inline-flex h-11 w-11 shrink-0 items-center justify-center gap-2.5 rounded-[6px] text-[16px] text-ink transition-[background-color,scale] duration-200 ease-out group-active:scale-[0.95] sm:w-[116px]",
          copied ? "bg-sun" : "bg-sky group-hover:bg-cream",
        )}
      >
        <span className="grid place-items-center *:col-start-1 *:row-start-1">
          <Icon
            icon={Copy01Icon}
            size={18}
            strokeWidth={1.8}
            className={cn("transition-[opacity,scale,rotate] duration-200 ease-out", copied ? "scale-50 opacity-0" : "group-hover:scale-110 group-hover:-rotate-6")}
          />
          <Icon icon={Tick02Icon} size={19} strokeWidth={2.2} className={cn("transition-[opacity,scale] duration-200 ease-out", !copied && "scale-50 opacity-0")} />
        </span>
        <span className="max-sm:hidden">{copied ? "Copied" : "Copy"}</span>
      </span>
      <span className="sr-only" aria-live="polite">
        {copied ? "Copied" : ""}
      </span>
    </button>
  );
}
