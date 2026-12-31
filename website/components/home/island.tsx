"use client";

import { type ComponentType, Suspense, lazy, use, useEffect, useRef, useState } from "react";

function Wait({ gate, children }: { gate: Promise<void>; children: React.ReactNode }) {
  use(gate);
  return children;
}

/** Says when the section beside it is live. */
function Live({ onLive }: { onLive: () => void }) {
  useEffect(onLive, [onLive]);
  return null;
}

/**
 * A section whose code loads when it's about to be seen, not with the page, so
 * big sections further down don't hold up the first paint. The server still
 * renders it in full, so it's there at once; React leaves that markup alone
 * until the section is within a screen of the viewport, then loads its code and
 * makes it live. A button pressed before then is pressed again once it is.
 */
export function island<P extends object>(load: () => Promise<ComponentType<P>>) {
  const Section = lazy(async () => ({ default: await load() }));

  return function Island(props: P) {
    const ref = useRef<HTMLDivElement>(null);
    const [gate] = useState(() => {
      let open = () => {};
      // On the server there's nothing to wait for.
      const opened = typeof window === "undefined" ? Promise.resolve() : new Promise<void>((resolve) => (open = resolve));
      let live = () => {};
      const lively = new Promise<void>((resolve) => (live = resolve));
      return { open, opened, live, lively };
    });

    useEffect(() => {
      const el = ref.current;
      if (!el) return;
      let waiting: HTMLElement | null = null;
      const near = new IntersectionObserver(([entry]) => entry.isIntersecting && gate.open(), { rootMargin: "100% 0px" });
      near.observe(el);
      // Tabbing into it wakes it too, wherever it is.
      el.addEventListener("focusin", gate.open, { once: true });
      // On the window, as React listens on the document and drops a press on a section that isn't live.
      const press = (event: MouseEvent) => {
        const button = event.target instanceof Element ? event.target.closest<HTMLElement>("button") : null;
        if (!button || !el.contains(button)) return;
        event.stopImmediatePropagation();
        waiting = button;
        gate.open();
      };
      window.addEventListener("click", press, { capture: true });
      const stop = () => window.removeEventListener("click", press, { capture: true });
      let gone = false;
      gate.lively.then(() => {
        stop();
        if (!gone && waiting?.isConnected) waiting.click();
      });
      return () => {
        gone = true;
        near.disconnect();
        el.removeEventListener("focusin", gate.open);
        stop();
      };
    }, [gate]);

    return (
      <div ref={ref}>
        <Suspense>
          <Wait gate={gate.opened}>
            <Section {...(props as P & React.JSX.IntrinsicAttributes)} />
            <Live onLive={gate.live} />
          </Wait>
        </Suspense>
      </div>
    );
  };
}
