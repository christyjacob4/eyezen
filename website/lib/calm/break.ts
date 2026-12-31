import { ease, type Field, INK } from "@/lib/dots/field";
import type { ExerciseId } from "@/lib/exercises";
import { calmGuides, drawFigure, onDark, onLight } from "./guides";
import { type BreakIdea, momentAt } from "./scene";

/** Exercises with a guide of their own. Looking into the distance has none: the scene is the view. */
const guided = (id: ExerciseId) => id !== "far-focus";

/** What to do now, if the exercise leads you through something. The first seconds are for reading what it's about. */
export const cueAt = (id: ExerciseId, t: number) => (guided(id) && t >= 6 ? calmGuides[id].cue(t) : null);

/**
 * A whole break screen, as the app draws it (eyezen/UI/Break/DotScreen.swift): the scene, the
 * exercise's guide in room kept clear for it, and a row of dots that fills as the time goes.
 */
export function drawBreak(f: Field, { scene, exercise, t, length }: { scene: BreakIdea; exercise: ExerciseId; t: number; length: number }) {
  const presence = guided(exercise) ? ease(t / 1.5) * (1 - ease((t - length + 1.2) / 1.2)) : 0;
  // Room for the guide, and for the time left at the bottom.
  const room = (x: number, y: number, at: number, wide: number, tall: number, strength: number) => {
    const away = Math.hypot(((x + 0.5) / f.columns - 0.5) / wide, ((y + 0.5) / f.rows - at) / tall);
    return away < 1 ? 1 - strength * ease((1 - away) / 0.45) : 1;
  };
  const clear = (x: number, y: number) => room(x, y, 0.5, 0.3, 0.36, 0.94 * presence) * room(x, y, 0.93, 30 / f.columns, 0.11, 0.92 * ease(t / 3));
  scene.draw({ ...f, time: t, dot: (x, y, size, color) => f.dot(x, y, size * clear(x, y), color) }, { ...momentAt(t, length), leave: 0 });
  if (presence > 0.02)
    drawFigure(f, exercise, t, { x: f.columns / 2, y: f.rows * 0.4 }, Math.min(f.rows * 0.17, f.columns * 0.2), scene.text === INK.ink ? onLight : onDark, presence);

  const [count, gap] = [20, 2];
  const [left, low] = [Math.round((f.columns - (count - 1) * gap) / 2), Math.round(f.rows * 0.9)];
  for (let i = 0; i < count; i++) f.dot(left + i * gap, low, (0.2 + 0.36 * ease(Math.min(1, t / length) * count - i)) * ease(t / 3), scene.text);
}
