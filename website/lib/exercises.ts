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
  /** Headline shown on the break screen */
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
    instruction: "Find something at least 20 feet (6 m) away and let your eyes rest on it.",
    summary: "The classic 20-20-20 look-away.",
    seconds: 20,
    icon: BinocularsIcon,
  },
  {
    id: "blink",
    name: "Blink Reset",
    title: "Blink slowly and fully",
    instruction: "Close your eyes, squeeze gently, then open. Fifteen times.",
    summary: "Close, squeeze, open, fifteen times.",
    seconds: 30,
    icon: EyeIcon,
  },
  {
    id: "movements",
    name: "Eye Movements",
    title: "Follow the dot",
    instruction: "Keep your head still and let your eyes follow the dot around the screen.",
    summary: "Left, right, up, down and across.",
    seconds: 24,
    icon: ArrowAllDirectionIcon,
  },
  {
    id: "near-far",
    name: "Near–Far Focus",
    title: "Shift your focus",
    instruction: "Focus on a fingertip held close, then on something far away. Keep alternating.",
    summary: "Alternate between close and distant points.",
    seconds: 24,
    icon: CenterFocusIcon,
  },
  {
    id: "palming",
    name: "Palming",
    title: "Rest your eyes in the dark",
    instruction: "Rub your palms warm, cup them over your closed eyes, and breathe slowly.",
    summary: "Warm palms over closed eyes.",
    seconds: 30,
    icon: HandIcon,
  },
  {
    id: "stretch",
    name: "Stand & Stretch",
    title: "Stand up and stretch",
    instruction: "Roll your shoulders, reach overhead, and loosen your neck.",
    summary: "Get out of the chair for a minute.",
    seconds: 60,
    icon: WorkoutStretchingIcon,
    longBreakOnly: true,
  },
  {
    id: "hydrate",
    name: "Hydrate",
    title: "Drink some water",
    instruction: "Fill a glass and finish it before you sit back down.",
    summary: "A glass of water, away from the desk.",
    seconds: 60,
    icon: GlassWaterIcon,
    longBreakOnly: true,
  },
  {
    id: "walk",
    name: "Walk",
    title: "Take a short walk",
    instruction: "A few minutes on your feet is good for your eyes and your back.",
    summary: "A few minutes on your feet.",
    seconds: 60,
    icon: WalkingIcon,
    longBreakOnly: true,
  },
];

export const shortBreakExercises = exercises.filter((e) => !e.longBreakOnly);
export const longBreakExercises = exercises.filter((e) => e.longBreakOnly);
