"use client";

import { useEffect, useReducer, useRef } from "react";
import { useInView } from "motion/react";
import { BreakScreen } from "@/components/replicas/break-screen";
import { Icon } from "@/components/ui/icon";
import { Section, SectionHeader } from "@/components/ui/section";
import { exercises, longBreakExercises, shortBreakExercises, type Exercise } from "@/lib/exercises";
import { cn } from "@/lib/utils";

type State = { index: number; remaining: number; total: number };
type Action = { type: "tick" } | { type: "select"; index: number } | { type: "skip" } | { type: "restart" };

const start = (index: number): State => ({
  index,
  remaining: exercises[index].seconds,
  total: exercises[index].seconds,
});

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case "tick":
      return state.remaining <= 1
        ? start((state.index + 1) % exercises.length)
        : { ...state, remaining: state.remaining - 1 };
    case "select":
      return start(action.index);
    case "skip":
      return start((state.index + 1) % exercises.length);
    case "restart":
      return start(state.index);
  }
}

export function Exercises() {
  const [state, dispatch] = useReducer(reducer, 0, start);
  const stageRef = useRef<HTMLDivElement>(null);
  const inView = useInView(stageRef, { amount: 0.4 });

  useEffect(() => {
    if (!inView) return;
    const id = setInterval(() => dispatch({ type: "tick" }), 1000);
    return () => clearInterval(id);
  }, [inView]);

  function select(id: Exercise["id"]) {
    dispatch({ type: "select", index: exercises.findIndex((e) => e.id === id) });
    // On narrow screens the stage sits below the list; bring it into view.
    const stage = stageRef.current;
    if (stage && !window.matchMedia("(min-width: 1024px)").matches) {
      const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
      stage.scrollIntoView({ behavior: reduce ? "auto" : "smooth", block: "center" });
    }
  }

  const current = exercises[state.index];
  const group = current.longBreakOnly ? longBreakExercises : shortBreakExercises;
  const step = group.findIndex((e) => e.id === current.id);

  return (
    <Section id="exercises" labelledBy="exercises-title" className="border-t border-border">
      <SectionHeader
        id="exercises-title"
        title="Breaks that actually rest your eyes"
        description="Staring at a wall for 20 seconds is a start. Eyezen walks you through short, guided exercises with an animated cue, and adds movement and water to longer breaks."
      />

      <div className="mt-14 grid grid-cols-1 gap-8 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)] lg:gap-10">
        <div className="space-y-8">
          <ExerciseGroup
            heading="During every break"
            items={shortBreakExercises}
            activeId={current.id}
            onSelect={select}
          />
          <ExerciseGroup
            heading="Long breaks add"
            items={longBreakExercises}
            activeId={current.id}
            onSelect={select}
          />
        </div>

        <div>
          <div ref={stageRef} className="overflow-hidden rounded-[20px]">
            <BreakScreen
              className="min-h-[600px] sm:min-h-[640px]"
              exercise={current}
              remaining={state.remaining}
              total={state.total}
              playing={inView}
              clock={current.longBreakOnly ? "Long break" : "Eye break"}
              status={`${step + 1} of ${group.length}`}
              secondary={{ label: "Restart", onClick: () => dispatch({ type: "restart" }) }}
              onSkip={() => dispatch({ type: "skip" })}
            />
          </div>
          <p className="mt-3 text-[13px] text-muted-foreground">
            This is the break screen, running live. Follow along if you like; it moves on by itself.
          </p>
        </div>
      </div>
    </Section>
  );
}

function ExerciseGroup({
  heading,
  items,
  activeId,
  onSelect,
}: {
  heading: string;
  items: Exercise[];
  activeId: string;
  onSelect: (id: Exercise["id"]) => void;
}) {
  return (
    <div>
      <h3 className="text-[13px] text-muted-foreground">{heading}</h3>
      <ul className="mt-3 space-y-1">
        {items.map((item) => {
          const active = item.id === activeId;
          return (
            <li key={item.id}>
              <button
                type="button"
                aria-pressed={active}
                onClick={() => onSelect(item.id)}
                className={cn(
                  "flex w-full items-center gap-3.5 rounded-[12px] border px-3 py-2.5 text-left transition-colors",
                  active
                    ? "border-border bg-surface shadow-block"
                    : "border-transparent hover:bg-surface-2",
                )}
              >
                <span
                  className={cn(
                    "grid size-9 shrink-0 place-items-center rounded-[9px] transition-colors",
                    active ? "bg-primary-soft text-primary-ink" : "bg-surface-2 text-muted-foreground",
                  )}
                >
                  <Icon icon={item.icon} size={18} />
                </span>
                <span className="min-w-0">
                  <span className="block text-[14.5px] text-foreground">{item.name}</span>
                  <span className="block truncate text-[13px] text-muted-foreground">{item.summary}</span>
                </span>
              </button>
            </li>
          );
        })}
      </ul>
    </div>
  );
}
