"use client";

import { useEffect, useRef, useState } from "react";
import { Copy01Icon, Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

const tones = {
  sky: "bg-sky text-ink hover:bg-pale",
  ink: "bg-ink text-cream hover:bg-[#2c3a33]",
  line: "text-ink ring-1 ring-ink ring-inset hover:bg-ink hover:text-cream",
};

/** The one-line install, for Terminal, and the only way to get Eyezen for now. Press anywhere on it to copy. */
export function CopyCommand({ tone = "ink", wide = false, className }: { tone?: keyof typeof tones; wide?: boolean; className?: string }) {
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
        "inline-flex min-h-[54px] max-w-full items-center gap-4 rounded-[7px] px-4 py-3 sm:gap-5 sm:px-5 text-left transition-colors duration-150",
        tones[tone],
        wide && "flex w-full justify-between",
        className,
      )}
    >
      <code className="min-w-0 font-mono text-[clamp(12px,3.6vw,15px)] leading-[1.5] tracking-normal">
        <span className="sr-only">Copy the install command: </span>
        {site.install}
      </code>
      <span aria-hidden className="inline-flex shrink-0 items-center gap-2 text-[15.5px]">
        <Icon icon={copied ? Tick02Icon : Copy01Icon} size={18} />
        {/* As wide as its longer word, so nothing moves. */}
        <span className="w-[3.6em] max-sm:hidden">{copied ? "Copied" : "Copy"}</span>
      </span>
      <span className="sr-only" aria-live="polite">
        {copied ? "Copied" : ""}
      </span>
    </button>
  );
}
