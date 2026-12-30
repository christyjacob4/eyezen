"use client";

import { useEffect, useRef, useState } from "react";
import { Copy01Icon, Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

/** The Homebrew command. Press anywhere on it to copy. `onLight` is for the flat colours. */
export function CopyCommand({ onLight = false, className }: { onLight?: boolean; className?: string }) {
  const [copied, setCopied] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  useEffect(() => () => clearTimeout(timer.current), []);

  async function copy() {
    try {
      await navigator.clipboard.writeText(site.brew);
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
        "inline-flex max-w-full items-center gap-4 rounded-[7px] px-4 py-3 text-left transition-colors",
        onLight ? "ring-1 ring-ink ring-inset hover:bg-ink hover:text-cream" : "bg-cream/10 hover:bg-cream/16",
        className,
      )}
    >
      <code className="min-w-0 font-mono text-[14.5px] leading-[1.45] tracking-normal">
        <span className="sr-only">Copy the install command: </span>
        brew install --cask christyjacob4/<wbr />eyezen/<wbr />eyezen
      </code>
      <Icon icon={copied ? Tick02Icon : Copy01Icon} size={18} className={copied && !onLight ? "text-sun" : undefined} />
      <span className="sr-only" aria-live="polite">
        {copied ? "Copied" : ""}
      </span>
    </button>
  );
}
