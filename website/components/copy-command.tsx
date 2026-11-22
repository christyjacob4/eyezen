"use client";

import { useEffect, useRef, useState } from "react";
import { Copy01Icon, Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

export function CopyCommand({ command = site.brew, className }: { command?: string; className?: string }) {
  const [copied, setCopied] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);

  useEffect(() => () => clearTimeout(timer.current), []);

  async function copy() {
    try {
      await navigator.clipboard.writeText(command);
      setCopied(true);
      clearTimeout(timer.current);
      timer.current = setTimeout(() => setCopied(false), 1800);
    } catch {
      // Clipboard can be unavailable (e.g. insecure context); the command stays selectable.
    }
  }

  return (
    <div
      className={cn(
        "flex min-h-11 w-full min-w-0 items-stretch rounded-[10px] border border-border bg-surface pl-3.5 shadow-block",
        className,
      )}
    >
      <span className="mr-2 self-center py-2.5 font-mono text-[13px] text-faint-foreground select-none" aria-hidden>
        $
      </span>
      <code className="min-w-0 flex-1 self-center py-2.5 font-mono text-[12.5px] leading-5 sm:text-[13px] text-foreground [overflow-wrap:break-word] sm:overflow-x-auto sm:whitespace-nowrap sm:[overflow-wrap:normal] sm:[scrollbar-width:none] sm:[&::-webkit-scrollbar]:hidden">
        {/* Allow line breaks after slashes on narrow screens rather than mid-word. */}
        {command.split("/").map((part, i, parts) => (
          <span key={i}>
            {part}
            {i < parts.length - 1 && (
              <>
                /<wbr />
              </>
            )}
          </span>
        ))}
      </code>
      <button
        type="button"
        onClick={copy}
        className="ml-2 grid w-11 shrink-0 place-items-center rounded-r-[10px] border-l border-border text-muted-foreground transition-colors hover:bg-surface-2 hover:text-foreground"
        aria-label={copied ? "Copied" : "Copy install command"}
      >
        <Icon icon={copied ? Tick02Icon : Copy01Icon} size={16} className={copied ? "text-primary-ink" : undefined} />
      </button>
      <span className="sr-only" aria-live="polite">
        {copied ? "Install command copied to clipboard" : ""}
      </span>
    </div>
  );
}
