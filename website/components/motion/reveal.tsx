"use client";

import { useCallback, useEffect, useRef } from "react";
import { RefreshIcon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { cn } from "@/lib/utils";

/**
 * Plays the CSS chart animations (the `m-*` classes in globals.css) inside an
 * element once, when it scrolls into view.
 *
 * The server never renders `data-motion`, so the resting markup is always the
 * finished chart. After hydration the element is "armed" (animations held on
 * their first frame) only if it is still below the fold, then switched to
 * "play" when it comes into view. With reduced motion nothing is armed.
 */
export function useReveal<T extends HTMLElement>() {
  const ref = useRef<T>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el || typeof IntersectionObserver === "undefined") return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

    // Already on screen at load (e.g. a reload mid-page): leave it complete
    // rather than blanking something the visitor is looking at.
    const rect = el.getBoundingClientRect();
    if (rect.top < window.innerHeight * 0.9 && rect.bottom > 0) return;

    el.dataset.motion = "armed";
    const observer = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) return;
        el.dataset.motion = "play";
        observer.disconnect();
      },
      { rootMargin: "0px 0px -18% 0px" },
    );
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  const replay = useCallback(() => replayReveal(ref.current), []);

  return { ref, replay };
}

/** Runs every animation in a revealed element again from the start. */
export function replayReveal(el: HTMLElement | null) {
  if (!el || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  delete el.dataset.motion;
  void el.offsetWidth; // flush styles so the animations restart
  el.dataset.motion = "play";
}

type RevealProps = React.ComponentProps<"div">;

export function Reveal({ children, ...props }: RevealProps) {
  const { ref } = useReveal<HTMLDivElement>();
  return (
    <div ref={ref} data-reveal="" {...props}>
      {children}
    </div>
  );
}

/** Replays the closest <Reveal>. Hidden when the visitor prefers reduced motion. */
export function ReplayButton({ className, children = "Replay" }: { className?: string; children?: React.ReactNode }) {
  return (
    <button
      type="button"
      onClick={(e) => replayReveal(e.currentTarget.closest<HTMLElement>("[data-reveal]"))}
      className={cn(
        "inline-flex h-8 items-center gap-1.5 rounded-[8px] px-2.5 text-[12.5px] text-muted-foreground transition-colors hover:bg-surface-2 hover:text-foreground motion-reduce:hidden",
        className,
      )}
    >
      <Icon icon={RefreshIcon} size={14} />
      {children}
    </button>
  );
}
