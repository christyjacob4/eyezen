import {
  ArrowAllDirectionIcon,
  BinocularsIcon,
  CenterFocusIcon,
  EyeIcon,
  GlassWaterIcon,
  HandIcon,
  WalkingIcon,
  WorkoutStretchingIcon,
} from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";

export type ExerciseId =
  | "far-focus"
  | "blink"
  | "movements"
  | "near-far"
  | "palming"
  | "stretch"
  | "hydrate"
  | "walk";

export type Exercise = {
  id: ExerciseId;
  name: string;
  /** The headline on the break screen, word for word as the app has it. */
  title: string;
  instruction: string;
  summary: string;
  /** Length used by the on-page preview */
  seconds: number;
  icon: IconSvgElement;
  longBreakOnly?: boolean;
};

export const exercises: Exercise[] = [
  {
    id: "far-focus",
    name: "Far Focus",
    title: "Look into the distance",
    instruction: "Find something at least 20 feet (6\u00a0m) away and let your eyes rest on it.",
    summary: "Rest your eyes on something far away.",
    seconds: 30,
    icon: BinocularsIcon,
  },
  {
    id: "blink",
    name: "Blink Reset",
    title: "Blink reset",
    instruction: "Close your eyes gently, squeeze for a moment, then open wide. Follow the rhythm.",
    summary: "Close, squeeze, open, fifteen times.",
    seconds: 30,
    icon: EyeIcon,
  },
  {
    id: "movements",
    name: "Eye Movements",
    title: "Follow the dot",
    instruction: "Keep your head still and follow the dot with just your eyes: left, right, up, down.",
    summary: "Left, right, up, down and across.",
    seconds: 30,
    icon: ArrowAllDirectionIcon,
  },
  {
    id: "near-far",
    name: "Near–Far Focus",
    title: "Near and far",
    instruction: "Hold up a thumb about 10\u00a0in (25\u00a0cm) away. Focus on it, then on something far. Switch with the guide.",
    summary: "Alternate between close and distant points.",
    seconds: 30,
    icon: CenterFocusIcon,
  },
  {
    id: "palming",
    name: "Palming",
    title: "Palming",
    instruction: "Rub your palms together until warm, cup them over your closed eyes, and breathe slowly.",
    summary: "Warm palms over closed eyes.",
    seconds: 30,
    icon: HandIcon,
  },
  {
    id: "stretch",
    name: "Stand & Stretch",
    title: "Stand and stretch",
    instruction: "Stand up. Roll your shoulders back, reach up tall, then tilt your head gently side to side.",
    summary: "Get out of the chair for a minute.",
    seconds: 60,
    icon: WorkoutStretchingIcon,
    longBreakOnly: true,
  },
  {
    id: "hydrate",
    name: "Hydrate",
    title: "Grab some water",
    instruction: "Refill your glass and take a few sips. Look out a window on the way if you can.",
    summary: "A glass of water, away from the desk.",
    seconds: 60,
    icon: GlassWaterIcon,
    longBreakOnly: true,
  },
  {
    id: "walk",
    name: "Walk",
    title: "Take a short walk",
    instruction: "Step away from your desk. Daylight and distance are both good for your eyes.",
    summary: "A few minutes on your feet.",
    seconds: 60,
    icon: WalkingIcon,
    longBreakOnly: true,
  },
];

export const shortBreakExercises = exercises.filter((e) => !e.longBreakOnly);
export const longBreakExercises = exercises.filter((e) => e.longBreakOnly);
