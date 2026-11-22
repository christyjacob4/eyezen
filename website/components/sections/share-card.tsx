"use client";

import { useId, useState } from "react";
import { motion } from "motion/react";
import { Download01Icon, Image01Icon } from "@hugeicons/core-free-icons";
import { useReveal } from "@/components/motion/reveal";
import { FocusCard } from "@/components/replicas/focus-card";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { Section, SectionHeader } from "@/components/ui/section";
import { cn } from "@/lib/utils";

const views = [
  { id: "day", label: "Day" },
  { id: "week", label: "Week" },
] as const;

type View = (typeof views)[number]["id"];

export function ShareCard() {
  const [view, setView] = useState<View>("day");
  const { ref } = useReveal<HTMLDivElement>();
  const groupId = useId();

  return (
    <Section id="share" labelledBy="share-title" className="relative overflow-hidden border-t border-border">
      <SectionHeader
        id="share-title"
        title="Your day, in one picture"
        description={
          <>
            Hit <span className="text-foreground">Share your day</span> in Eyezen and it draws this card for you in one
            click: your focus, breaks, rhythm and top apps, ready to post or keep.
          </>
        }
      />

      <div className="mt-12 flex flex-wrap items-center justify-between gap-3">
        <div role="group" aria-label="Card period" className="inline-flex rounded-[10px] border border-border bg-surface-2 p-0.5">
          {views.map((v) => {
            const selected = v.id === view;
            return (
              <button
                key={v.id}
                type="button"
                aria-pressed={selected}
                onClick={() => setView(v.id)}
                className={cn(
                  "relative h-8 rounded-[8px] px-4 text-[13px] transition-colors",
                  selected ? "text-foreground" : "text-muted-foreground hover:text-foreground",
                )}
              >
                {selected && (
                  <motion.span
                    layoutId={`${groupId}-pill`}
                    className="absolute inset-0 rounded-[8px] border border-border bg-surface shadow-block"
                    transition={{ type: "spring", bounce: 0.15, duration: 0.4 }}
                  />
                )}
                <span className="relative">{v.label}</span>
              </button>
            );
          })}
        </div>
        <p className="inline-flex items-center gap-2 text-[13px] text-muted-foreground">
          <Icon icon={Image01Icon} size={15} />
          1200 × 630 image · Sample data
        </p>
      </div>

      <div ref={ref} className="relative mt-4">
        {/* A soft halo so the dark card sits on the page rather than in a hole. */}
        <div
          aria-hidden
          className="pointer-events-none absolute -inset-x-8 -inset-y-10 -z-10 bg-[radial-gradient(50%_60%_at_50%_45%,rgb(34_197_94/0.16),transparent_70%)] blur-2xl dark:bg-[radial-gradient(50%_60%_at_50%_45%,rgb(34_197_94/0.22),transparent_70%)]"
        />
        <div className="rounded-[26px] shadow-[0_40px_80px_-32px_rgb(7_11_9/0.55)] dark:shadow-[0_40px_90px_-30px_rgb(0_0_0/0.9)]">
          <FocusCard key={view} variant={view} />
        </div>
      </div>

      <div className="mt-6 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <p className="max-w-[60ch] text-[14px] leading-relaxed text-muted-foreground text-pretty">
          The card is made on your Mac from your own history. Nothing is uploaded; you choose where it goes.
        </p>
        <Button asChild variant="secondary" size="sm" className="self-start sm:self-auto">
          <a href="/opengraph-image" download="eyezen-focus-card-sample.png">
            <Icon icon={Download01Icon} size={15} />
            Download the sample card
          </a>
        </Button>
      </div>
    </Section>
  );
}
