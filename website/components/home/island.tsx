"use client";

import { type ComponentType, Suspense, lazy, use, useEffect, useRef, useState } from "react";

/** Only touch, key or pointer input needs a section right away, wherever it is. */
const INPUT = ["pointerdown", "keydown", "focusin"] as const;

function Wait({ gate, children }: { gate: Promise<void>; children: React.ReactNode }) {
  use(gate);
  return children;
}

/**
 * A section whose code loads when it is about to be seen, not with the page.
 * The server still renders it in full, so it shows at once; React keeps that
 * markup as it is (the boundary suspends while hydrating) until the section
 * is within a screen of the viewport or someone touches it, then loads its
 * code and makes it live. Keeps big, below-the-fold sections off the path to
 * the first paint.
 */
export function island<P extends object>(load: () => Promise<ComponentType<P>>) {
  const Section = lazy(async () => ({ default: await load() }));

  return function Island(props: P) {
    const ref = useRef<HTMLDivElement>(null);
    const [gate] = useState(() => {
      if (typeof window === "undefined") return { open: () => {}, opened: Promise.resolve() };
      let open = () => {};
      const opened = new Promise<void>((resolve) => (open = resolve));
      return { open, opened };
    });

    useEffect(() => {
      const el = ref.current;
      if (!el) return;
      const near = new IntersectionObserver(([entry]) => entry.isIntersecting && gate.open(), { rootMargin: "100% 0px" });
      near.observe(el);
      for (const type of INPUT) el.addEventListener(type, gate.open, { once: true, capture: true });
      return () => {
        near.disconnect();
        for (const type of INPUT) el.removeEventListener(type, gate.open, { capture: true });
      };
    }, [gate]);

    return (
      <div ref={ref}>
        <Suspense>
          <Wait gate={gate.opened}>
            <Section {...(props as P & React.JSX.IntrinsicAttributes)} />
          </Wait>
        </Suspense>
      </div>
    );
  };
}
