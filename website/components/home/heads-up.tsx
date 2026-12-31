"use client";

import { motion, useReducedMotion } from "motion/react";
import { useEffect, useRef, useState } from "react";
import { Mark } from "@/components/home/mark";
import { ideas } from "@/lib/calm/ideas";
import { cn } from "@/lib/utils";

/** The app's looks for the heads-up, as in Settings. The scene look borrows a break screen's colours. */
const LOOKS = [
  { id: "cream", name: "Cream", ground: "#fff9ec", text: "#17211c", dots: "#119149" },
  { id: "ink", name: "Ink", ground: "#17211c", text: "#fff9ec", dots: "#ffdc3d" },
  { id: "sky", name: "Sky", ground: "#bbd4ff", text: "#17211c", dots: "#17211c" },
  { id: "leaf", name: "Leaf", ground: "#25b35f", text: "#17211c", dots: "#17211c" },
  { id: "sun", name: "Sun", ground: "#ffdc3d", text: "#17211c", dots: "#17211c" },
  { id: "scene", name: "Match the scene" },
] as const;
type LookId = (typeof LOOKS)[number]["id"];

const INK = "#17211c";
const CREAM = "#fff9ec";
const MINUTE = 60;
const DOTS = 30;
const HOLD = 2000;

const scenes = ideas.map((i) => ({ ground: i.ground, text: i.text }));
/** The swatch for the scene look: a circle split between two scenes' grounds. */
const groundOf = (id: string) => ideas.find((i) => i.id === id)?.ground ?? INK;
const split = `linear-gradient(135deg, ${groundOf("petals")} 50%, ${groundOf("pond")} 50%)`;

const clock = (s: number) => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
/** Light text means a dark ground, where the icon tile goes light. */
const isLight = (hex: string) => parseInt(hex.slice(1, 3), 16) > 160;

type Phase = "run" | "now" | "snoozed";

/** The heads-up, drawn as the app draws it: 360 wide, counting down, with the same two buttons. */
function HeadsUp({ ground, text, dots }: { ground: string; text: string; dots: string }) {
  const reduce = useReducedMotion();
  const [{ phase, left, cycle }, set] = useState({ phase: "run" as Phase, left: MINUTE, cycle: 0 });

  useEffect(() => {
    const t = setTimeout(
      () => {
        if (phase === "run" && left > 0) set((s) => ({ ...s, left: s.left - 1 }));
        else if (phase === "run") set((s) => ({ ...s, phase: "now" }));
        else set((s) => ({ phase: "run", left: MINUTE, cycle: s.cycle + 1 }));
      },
      phase === "run" ? 1000 : HOLD,
    );
    return () => clearTimeout(t);
  }, [phase, left, cycle]);

  const lit = Math.ceil((phase === "snoozed" ? MINUTE : left) / (MINUTE / DOTS));
  const light = isLight(text);
  const title = phase === "now" ? "Time to look up" : phase === "snoozed" ? "Snoozed for 5 minutes" : "Break in 1 minute";
  const line = phase === "now" ? "Look into the distance." : phase === "snoozed" ? "We’ll remind you again." : "Next: look into the distance.";
  const time = phase === "snoozed" ? "5:00" : clock(left);
  const fade = "transition-[background-color,color,opacity] duration-300 ease-out";
  const buttons: [string, () => void][] = [
    ["Start now", () => set((s) => ({ ...s, phase: "now", left: 0 }))],
    ["Snooze 5 min", () => set((s) => ({ ...s, phase: "snoozed" }))],
  ];

  return (
    <motion.div
      key={cycle}
      initial={cycle === 0 ? false : { opacity: 0, y: reduce ? 0 : -12 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
      role="group"
      aria-label="A heads-up, shown as a demo"
      className={cn("relative mx-auto w-full max-w-[360px] rounded-[18px] p-4 pb-[34px]", fade)}
      style={{
        backgroundColor: ground,
        color: text,
        boxShadow: "0 0 0 1px rgb(23 33 28 / 0.08), 0 18px 40px -14px rgb(23 33 28 / 0.55), 0 4px 12px -4px rgb(23 33 28 / 0.25)",
      }}
    >
      <div className="flex gap-3">
        <span
          className={cn("grid size-11 shrink-0 place-items-center rounded-[10px]", fade)}
          style={{ backgroundColor: light ? text : INK, color: light ? ground : CREAM }}
        >
          <Mark rows={5} className="size-[74%]" />
        </span>
        <div className="min-w-0 flex-1">
          <div className="flex items-baseline justify-between gap-3">
            <p className="truncate text-[15px] font-semibold leading-[1.35]">{title}</p>
            <span className="shrink-0 text-[13px] tabular-nums opacity-65">{time}</span>
          </div>
          <p className="mt-0.5 truncate text-[13px] leading-[1.35] opacity-65">{line}</p>
        </div>
      </div>
      <div className="mt-3 grid grid-cols-2 gap-2 text-[13px] font-medium">
        {buttons.map(([label, go]) => (
          <button
            key={label}
            type="button"
            onClick={go}
            className={cn("h-9 rounded-lg outline-offset-2 hover:brightness-95 focus-visible:outline-2", fade)}
            style={{ backgroundColor: `color-mix(in srgb, ${text} ${light ? 14 : 11}%, transparent)`, outlineColor: text }}
          >
            {label}
          </button>
        ))}
      </div>
      <div aria-hidden className="absolute inset-x-4 bottom-3 flex justify-between">
        {Array.from({ length: DOTS }, (_, i) => (
          <span
            key={i}
            className={cn("size-[5px] rounded-full", fade)}
            style={{ backgroundColor: dots, opacity: i < lit ? 1 : 0.16 }}
          />
        ))}
      </div>
    </motion.div>
  );
}

/** The first card in the feature grid: the heads-up, live, and six looks to try on it. */
export function HeadsUpCard() {
  const [look, setLook] = useState<LookId>("cream");
  const [scene, setScene] = useState(scenes[0]);
  const last = useRef(0);

  const pick = (id: LookId) => {
    if (id === "scene") {
      // A different scene each time it's chosen.
      // Stepping by 5 through 12 scenes visits them all before any comes round again.
      let n = (last.current + 5) % scenes.length;
      while (scenes[n].ground === scene.ground) n = (n + 5) % scenes.length;
      last.current = n;
      setScene(scenes[n]);
    }
    setLook(id);
  };

  const chosen = LOOKS.find((l) => l.id === look)!;
  const colours = "ground" in chosen ? chosen : { ground: scene.ground, text: scene.text, dots: scene.text };

  return (
    <article className="flex flex-col overflow-hidden rounded-[10px] bg-sky lg:col-span-7">
      <div className="flex flex-1 flex-col justify-center px-6 pt-10 lg:px-14 lg:pt-14">
        <HeadsUp {...colours} />
        <fieldset className="mt-7 flex flex-col items-center">
          <legend className="sr-only">Heads-up look</legend>
          <div className="flex justify-center gap-3.5">
            {LOOKS.map((l) => (
              <label key={l.id} title={l.name} className="relative block cursor-pointer">
                <input
                  type="radio"
                  name="heads-up-look"
                  value={l.id}
                  checked={look === l.id}
                  onChange={() => pick(l.id)}
                  onClick={() => look === "scene" && l.id === "scene" && pick("scene")}
                  className="peer sr-only"
                />
                <span className="sr-only">{l.name}</span>
                <span
                  aria-hidden
                  className="block size-7 rounded-full shadow-[inset_0_0_0_1px_rgb(23_33_28/0.18)] transition-shadow duration-300 peer-checked:shadow-[inset_0_0_0_1px_rgb(23_33_28/0.18),0_0_0_2px_var(--sky),0_0_0_4px_var(--ink)] peer-focus-visible:outline-2 peer-focus-visible:outline-offset-[5px] peer-focus-visible:outline-ink"
                  style={{ background: "ground" in l ? l.ground : split }}
                />
              </label>
            ))}
          </div>
          <p aria-hidden className="soft mt-3 h-5 text-[14px] leading-5">
            {chosen.name}
          </p>
        </fieldset>
      </div>
      <div className="mt-auto p-6 pt-8 lg:p-8">
        <h3 className="display text-[clamp(28px,2.25vw,36px)] leading-[1.05] tracking-[-0.035em]">A heads-up first</h3>
        <p className="mt-3 max-w-[34em] soft text-[17px] leading-[1.42]">
          A minute’s notice, in the colour you like, or the next break’s.
        </p>
      </div>
    </article>
  );
}
