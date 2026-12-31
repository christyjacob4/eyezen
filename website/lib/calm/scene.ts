import { ease, type Field } from "@/lib/dots/field";

/** Seconds: a short break, the way out of it, and a rest before a preview starts again. */
export const BREAK = 20;
export const LEAVE = 2.5;
const REST = 1.5;

export type Moment = {
  /** Seconds into the break. It stops when the break does. */
  t: number;
  /** 0 to 1 over the break, evenly. Whatever tells the time follows this. */
  done: number;
  /** 0 to 1 over the first three seconds, eased. The scene arrives with it. */
  arrive: number;
  /** 0 to 1 over the last two and a half, eased, once the break is done. The scene goes with it. */
  leave: number;
};

export function momentAt(time: number, length = BREAK): Moment {
  const now = time % (length + LEAVE + REST);
  return { t: Math.min(now, length), done: Math.min(1, now / length), arrive: ease(now / 3), leave: ease((now - length) / LEAVE) };
}

/** A short sound at a moment, such as a drop landing. */
export type Cue = {
  /** Seconds into the break. */
  at: number;
  /** A file in public/sounds, without its ending. */
  sound: string;
  /** 0 to 1. */
  volume: number;
  /** -1 is left, 1 is right. */
  pan: number;
  /** 1 is as recorded, and higher is faster and higher in pitch. */
  rate: number;
};

export type BreakIdea = {
  id: string;
  name: string;
  /** What you see and hear, in a sentence. */
  idea: string;
  /** The flat colour behind the dots, and the words on it. */
  ground: string;
  text: string;
  /** Where the words sit, so the picture can leave them room. */
  words: "middle" | "upper" | "lower";
  /** Draws a frame of a break of any length, from 20 seconds to 15 minutes. */
  draw: (f: Field, m: Moment) => void;
  /** Its sound, a loop in public/sounds without its ending. The same as `id` unless it's all cues. */
  loop?: string;
  /** The soft, slow tone under it. */
  tone: "tone-warm" | "tone-air" | "tone-night";
  /** The moments between two times that have a sound of their own. */
  cues?: (from: number, to: number) => Cue[];
};
