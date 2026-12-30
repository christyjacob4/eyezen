"use client";

import { useEffect, useReducer, useRef } from "react";
import { useInView } from "motion/react";
import { exercises, longBreakExercises, shortBreakExercises, type Exercise } from "@/lib/exercises";

type State = { index: number; remaining: number };
type Action = { type: "tick" | "skip" | "restart" } | { type: "select"; index: number };

const start = (index: number): State => ({ index, remaining: exercises[index].seconds });

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case "tick":
      return state.remaining <= 1 ? start((state.index + 1) % exercises.length) : { ...state, remaining: state.remaining - 1 };
    case "select":
      return start(action.index);
    case "skip":
      return start((state.index + 1) % exercises.length);
    case "restart":
      return start(state.index);
  }
}

/**
 * The eight guided exercises, running one after another while `ref` is on
 * screen. `screenProps` drives the real break screen:
 *
 *   const [ref, ex] = useExercises<HTMLDivElement>();
 *   <div ref={ref}><BreakScreen {...ex.screenProps} className="min-h-[600px]" /></div>
 */
export function useExercises<E extends HTMLElement = HTMLDivElement>() {
  const [state, dispatch] = useReducer(reducer, 0, start);
  const ref = useRef<E>(null);
  const inView = useInView(ref, { amount: 0.3 });

  useEffect(() => {
    if (!inView) return;
    const id = setInterval(() => dispatch({ type: "tick" }), 1000);
    return () => clearInterval(id);
  }, [inView]);

  const current = exercises[state.index];
  const group = current.longBreakOnly ? longBreakExercises : shortBreakExercises;
  const restart = () => dispatch({ type: "restart" });
  const skip = () => dispatch({ type: "skip" });

  const running = {
    inView,
    current,
    remaining: state.remaining,
    elapsed: current.seconds - state.remaining,
    select: (id: Exercise["id"]) => dispatch({ type: "select", index: exercises.findIndex((e) => e.id === id) }),
    skip,
    restart,
    screenProps: {
      exercise: current,
      remaining: state.remaining,
      total: current.seconds,
      playing: inView,
      clock: current.longBreakOnly ? "Long break" : "Eye break",
      status: `${group.findIndex((e) => e.id === current.id) + 1} of ${group.length}`,
      secondary: { label: "Restart", onClick: restart },
      onSkip: skip,
    },
  };
  return [ref, running] as const;
}
