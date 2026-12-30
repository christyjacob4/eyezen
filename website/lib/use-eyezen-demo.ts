"use client";

import { useEffect, useReducer, useRef } from "react";
import { useInView } from "motion/react";
import { exercises } from "@/lib/exercises";
import { formatClock } from "@/lib/format";
import { dayStats } from "@/lib/sample-data";

const FOCUS_SECONDS = 20 * 60;
const BREAK_SECONDS = 20;
/** 6:02 PM, at the end of the sample Sunday. */
const OPENING_TIME = (18 * 60 + 2) * 60;

type State = {
  now: number;
  remaining: number;
  total: number;
  paused: boolean;
  onBreak: boolean;
  byHand: boolean;
  breakLeft: number;
  breaks: number;
};

type Action = { type: "tick" | "togglePause" | "breakNow" | "snooze" | "snoozeBreak" | "skip" };

const initialState: State = {
  now: OPENING_TIME,
  remaining: 12 * 60 + 34,
  total: FOCUS_SECONDS,
  paused: false,
  onBreak: false,
  byHand: false,
  breakLeft: BREAK_SECONDS,
  breaks: dayStats.breaksTaken,
};

const backToWork = (state: State): State => ({
  ...state,
  onBreak: false,
  byHand: false,
  paused: false,
  remaining: FOCUS_SECONDS,
  total: FOCUS_SECONDS,
});

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case "tick": {
      const next = { ...state, now: state.now + 1 };
      if (state.onBreak) {
        return state.breakLeft <= 1 ? { ...backToWork(next), breaks: state.breaks + 1 } : { ...next, breakLeft: state.breakLeft - 1 };
      }
      if (state.paused) return next;
      if (state.remaining <= 1) return { ...next, onBreak: true, breakLeft: BREAK_SECONDS };
      return { ...next, remaining: state.remaining - 1 };
    }
    case "togglePause":
      return { ...state, paused: !state.paused };
    case "breakNow":
      return { ...state, onBreak: true, byHand: true, breakLeft: BREAK_SECONDS };
    case "snooze": {
      const remaining = state.remaining + 5 * 60;
      return { ...state, remaining, total: Math.max(state.total, remaining) };
    }
    case "snoozeBreak":
      return { ...backToWork(state), remaining: 5 * 60, total: 5 * 60 };
    case "skip":
      return backToWork(state);
  }
}

/** 65040 -> "6:04 PM" */
export function timeOfDay(seconds: number) {
  const minutes = Math.floor(seconds / 60);
  const hour = Math.floor(minutes / 60) % 24;
  return `${((hour + 11) % 12) + 1}:${String(minutes % 60).padStart(2, "0")} ${hour < 12 ? "AM" : "PM"}`;
}

/**
 * The running app, without any looks: a timer you can pause, snooze or end
 * with a break, and the props the real panel and break screen take.
 *
 *   const [ref, demo] = useEyezenDemo<HTMLDivElement>();
 *   <div ref={ref}>
 *     <ProductScope><MenubarPopover {...demo.panelProps} /></ProductScope>
 *     {demo.onBreak && <BreakScreen {...demo.breakProps} className="absolute inset-0" />}
 *   </div>
 */
export function useEyezenDemo<E extends HTMLElement = HTMLDivElement>() {
  const [state, dispatch] = useReducer(reducer, initialState);
  const ref = useRef<E>(null);
  const inView = useInView(ref);

  useEffect(() => {
    if (!inView) return;
    const id = setInterval(() => dispatch({ type: "tick" }), 1000);
    return () => clearInterval(id);
  }, [inView]);

  const { onBreak } = state;
  useEffect(() => {
    if (!onBreak) return;
    // The real break screen's keys, while it's up.
    const onKey = (e: KeyboardEvent) => {
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      if (e.key === "Escape") dispatch({ type: "skip" });
      else if (e.key.toLowerCase() === "s") dispatch({ type: "snoozeBreak" });
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onBreak]);

  const breakNow = () => dispatch({ type: "breakNow" });
  const togglePause = () => dispatch({ type: "togglePause" });
  const snooze = () => dispatch({ type: "snooze" });
  const skip = () => dispatch({ type: "skip" });

  const demo = {
    inView,
    onBreak,
    paused: state.paused,
    remaining: state.remaining,
    total: state.total,
    breakLeft: state.breakLeft,
    /** "12:34" until the next break. */
    clock: formatClock(state.remaining),
    /** "6:02 PM" */
    time: timeOfDay(state.now),
    /** 0 just after a break, 1 when the next one is due. */
    progress: 1 - state.remaining / state.total,
    breakNow,
    togglePause,
    snooze,
    skip,
    panelProps: {
      remaining: state.remaining,
      total: state.total,
      paused: state.paused,
      breakAt: timeOfDay(state.now + state.remaining),
      onTogglePause: togglePause,
      onBreakNow: breakNow,
      onSnooze: snooze,
    },
    breakProps: {
      exercise: exercises[0],
      remaining: state.breakLeft,
      total: BREAK_SECONDS,
      playing: inView,
      clock: timeOfDay(state.now),
      status: `Break ${state.breaks + 1} today`,
      secondary: { label: "Snooze 5 min", hint: "S", onClick: () => dispatch({ type: "snoozeBreak" }) },
      onSkip: skip,
      skipHint: "esc",
      focusSkip: state.byHand,
    },
  };
  return [ref, demo] as const;
}
