"use client";

import { useId, useRef, useState } from "react";
import { AnimatePresence, motion } from "motion/react";
import { AppleIcon, BatteryFullIcon, ViewIcon, Wifi01Icon } from "@hugeicons/core-free-icons";
import { Halftone } from "@/components/dots/dot-picture";
import { useReveal } from "@/components/motion/reveal";
import { BreakScreen } from "@/components/replicas/break-screen";
import { DashboardWindow } from "@/components/replicas/dashboard-window";
import { MenubarPopover } from "@/components/replicas/menubar-popover";
import { ProductScope } from "@/components/replicas/product-scope";
import { ShareSheet, YourYear, useShare } from "@/components/replicas/share-sheet";
import { Icon } from "@/components/ui/icon";
import { exercises } from "@/lib/exercises";
import { useExercises } from "@/lib/use-exercises";
import { useEyezenDemo } from "@/lib/use-eyezen-demo";
import { cn } from "@/lib/utils";
import { CenterHead, Ground, wide } from "./layout";

const tabs = [
  { id: "menu", label: "Menu bar", note: "The timer and your day so far, one click away. The buttons work." },
  { id: "break", label: "Break", note: "What covers your displays when it’s time. Pick an exercise to see it." },
  { id: "today", label: "Today", note: "Where the day went. Focus time and breaks are free; rings, apps, sites and Claude Code sessions come with Pro." },
  { id: "year", label: "Your Year", note: "Every day gets a print of its hours, and Pro keeps them all." },
  { id: "share", label: "Share", note: "Any day, as a picture. It’s made on your Mac, and you choose where it goes." },
] as const;

type TabId = (typeof tabs)[number]["id"];

const panelButton = "min-h-12 rounded-[7px] bg-ink px-5 text-[17px] text-cream transition-colors hover:bg-[#2c3a33]";

/** The real app's screens, in a window on the halftone. */
export function Tour() {
  const [tab, setTab] = useState<TabId>("menu");
  const share = useShare();
  const id = useId();
  const list = useRef<HTMLDivElement>(null);
  const current = tabs.find((t) => t.id === tab)!;

  const onKeyDown = (e: React.KeyboardEvent) => {
    const at = tabs.findIndex((t) => t.id === tab);
    const to = { ArrowRight: at + 1, ArrowLeft: at - 1, Home: 0, End: tabs.length - 1 }[e.key];
    if (to === undefined) return;
    e.preventDefault();
    const next = tabs[(to + tabs.length) % tabs.length].id;
    setTab(next);
    list.current?.querySelector<HTMLElement>(`[data-tab="${next}"]`)?.focus();
  };

  return (
    <Ground color="cream" id="tour" labelledBy="tour-title">
      <div className={wide}>
        <CenterHead id="tour-title" title="One click from your menu bar">
          The timer, the break and where your day went. It all works here too, so go ahead and press things.
        </CenterHead>

        <div className="mt-9 flex justify-center">
          <div
            ref={list}
            role="tablist"
            aria-label="Parts of the app"
            onKeyDown={onKeyDown}
            className="flex max-w-full gap-0.5 overflow-x-auto rounded-[9px] bg-ink/[0.07] p-1.5 [scrollbar-width:none]"
          >
            {tabs.map((t) => (
              <button
                key={t.id}
                type="button"
                role="tab"
                data-tab={t.id}
                id={`${id}-${t.id}`}
                aria-selected={t.id === tab}
                aria-controls={`${id}-panel`}
                tabIndex={t.id === tab ? 0 : -1}
                onClick={() => setTab(t.id)}
                className={cn(
                  "min-h-11 shrink-0 rounded-[6px] px-4 text-[16.5px] whitespace-nowrap transition-colors duration-150 sm:px-5",
                  t.id === tab ? "bg-ink text-cream" : "text-ink/75 hover:text-ink",
                )}
              >
                {t.label}
              </button>
            ))}
          </div>
        </div>

        <div
          role="tabpanel"
          id={`${id}-panel`}
          aria-labelledby={`${id}-${tab}`}
          className="relative mt-9 overflow-hidden rounded-[12px] bg-sky"
          onClickCapture={(e) => {
            // The Share button on the app's Today page opens the share sheet, as it does in the app.
            if (!(e.target as HTMLElement).closest('a[href="#share"]')) return;
            e.preventDefault();
            setTab("share");
          }}
        >
          <Halftone cols={140} rows={44} fade={34} ink="g" className="absolute inset-x-0 bottom-0 h-[62%] max-h-[480px] w-full" />
          <div className="relative px-3 pt-3 sm:px-[5.2%] sm:pt-14">
            {tab === "menu" && <MenuTab />}
            {tab === "break" && <BreakTab />}
            {tab === "today" && <TodayTab />}
            {tab === "year" && (
              <div className="pb-3 sm:pb-12">
                <ProductScope>
                  <YourYear share={share} />
                </ProductScope>
                <div className="mt-4 flex justify-center">
                  <button type="button" onClick={() => setTab("share")} className={panelButton}>
                    See {share.day.label.replace(/^\w+, /, "")} as a card
                  </button>
                </div>
              </div>
            )}
            {tab === "share" && (
              <ProductScope className="mx-auto max-w-[980px] pb-3 sm:pb-14">
                <ShareSheet share={share} />
              </ProductScope>
            )}
          </div>
        </div>
        <p className="mx-auto mt-5 max-w-[40em] text-center text-[17px] leading-[1.45] text-ink/75 text-balance" aria-live="polite">
          {current.note}
        </p>
      </div>
    </Ground>
  );
}

const code: [indent: number, parts: [tone: string, text: string][]][] = [
  [0, [["text-sky", "async function "], ["text-sun", "ship"], ["", "(branch: string) {"]]],
  [1, [["text-sky", "const "], ["", "build = "], ["text-sky", "await "], ["text-sun", "compile"], ["", "(branch)"]]],
  [1, [["text-sky", "if "], ["", "(!build.ok) "], ["text-sky", "return "], ["text-sun", "retry"], ["", "(branch)"]]],
  [0, []],
  [1, [["text-cream/50", "// 19 minutes in. Nearly there."]]],
  [1, [["text-sky", "await "], ["text-sun", "test"], ["", "(build, { watch: "], ["text-[#7fe0a6]", "false"], ["", " })"]]],
  [1, [["text-sky", "await "], ["text-sun", "deploy"], ["", "(build)"]]],
  [0, []],
  [1, [["text-sky", "return "], ["", "{ branch, at: Date."], ["text-sun", "now"], ["", "() }"]]],
  [0, [["", "}"]]],
];

function MenuTab() {
  const [ref, demo] = useEyezenDemo<HTMLDivElement>();
  return (
    <div ref={ref} className="relative h-[712px] overflow-hidden rounded-t-[12px] bg-pale">
      <div className="relative z-20 flex h-9 items-center justify-between bg-cream px-3.5 font-sans text-[13px] tracking-normal text-ink" aria-hidden>
        <div className="flex items-center gap-4.5">
          <Icon icon={AppleIcon} size={15} strokeWidth={2} />
          <span className="font-medium">Editor</span>
          <span className="hidden gap-4.5 text-ink/75 md:flex">
            <span>File</span>
            <span>Edit</span>
            <span>View</span>
            <span>Run</span>
          </span>
        </div>
        <div className="flex items-center gap-3.5">
          <span className={cn("flex items-center gap-1.5 rounded-full bg-ink px-2.5 py-0.5 text-cream", demo.paused && "*:opacity-60")}>
            <Icon icon={ViewIcon} size={15} strokeWidth={1.9} />
            <span className="tabular font-medium">{demo.clock}</span>
          </span>
          <Icon icon={Wifi01Icon} size={15} className="hidden sm:block" />
          <Icon icon={BatteryFullIcon} size={17} className="hidden sm:block" />
          <span className="tabular">Sun {demo.time}</span>
        </div>
      </div>

      {/* Someone's work, still open behind the panel. */}
      <div aria-hidden className="absolute top-[76px] left-[4%] hidden w-[58%] overflow-hidden rounded-[10px] bg-ink text-cream md:block">
        <div className="flex h-10 items-center gap-2 border-b border-cream/12 px-4 font-mono text-[13px] tracking-normal text-cream/70">
          <span className="size-2.5 rounded-full bg-cream/25" />
          <span className="size-2.5 rounded-full bg-cream/25" />
          <span className="size-2.5 rounded-full bg-cream/25" />
          <span className="ml-3">ship.ts</span>
        </div>
        <pre className="px-4 py-5 font-mono text-[14.5px] leading-[1.95] tracking-normal lg:text-[16px]">
          {code.map(([indent, parts], i) => (
            <div key={i} className="whitespace-pre">
              <span className="mr-5 inline-block w-5 text-right text-cream/50">{i + 1}</span>
              {"  ".repeat(indent)}
              {parts.map(([tone, text], j) => (
                <span key={j} className={tone}>
                  {text}
                </span>
              ))}
            </div>
          ))}
        </pre>
      </div>

      <div className="absolute inset-x-3 top-[46px] sm:right-[clamp(12px,5%,76px)] sm:left-auto sm:w-[340px]" inert={demo.onBreak}>
        <ProductScope>
          <MenubarPopover {...demo.panelProps} className="mx-auto" />
        </ProductScope>
      </div>

      <AnimatePresence>
        {demo.onBreak && (
          <motion.div key="break" className="absolute inset-0 z-30" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.6 }}>
            <ProductScope className="h-full">
              <BreakScreen {...demo.breakProps} className="absolute inset-0" />
            </ProductScope>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

function BreakTab() {
  const [ref, ex] = useExercises<HTMLDivElement>();
  return (
    <div ref={ref} className="overflow-hidden rounded-t-[14px] bg-ink px-1.5 pt-1.5 sm:px-2.5 sm:pt-2.5">
      <ProductScope>
        <BreakScreen {...ex.screenProps} className="h-[600px] rounded-[5px]" />
      </ProductScope>
      <div className="bg-ink px-3 py-3 sm:px-4" role="group" aria-label="Exercises">
        <div className="flex flex-wrap justify-center gap-1">
          {exercises.map((e) => (
            <button
              key={e.id}
              type="button"
              aria-pressed={e.id === ex.current.id}
              onClick={() => ex.select(e.id)}
              className={cn(
                "min-h-11 rounded-[6px] px-3.5 text-[15.5px] whitespace-nowrap transition-colors",
                e.id === ex.current.id ? "bg-sun text-ink" : "text-cream/75 hover:text-cream",
              )}
            >
              {e.name}
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}

function TodayTab() {
  const [open, setOpen] = useState(false);
  const { ref } = useReveal<HTMLDivElement>();
  return (
    <div ref={ref} className={cn("relative", open ? "pb-3 sm:pb-14" : "h-[620px] overflow-hidden")}>
      <ProductScope>
        <DashboardWindow />
      </ProductScope>
      {!open && (
        <div className="absolute inset-x-0 bottom-0 flex justify-center bg-linear-to-t from-cream via-cream/85 to-cream/0 pt-24 pb-6 md:left-[210px]">
          <button type="button" onClick={() => setOpen(true)} className={panelButton}>
            Show the whole page
          </button>
        </div>
      )}
    </div>
  );
}
