import { DotLoop } from "@/components/dots/dot-loop";
import { exerciseIcon } from "@/lib/dots/exercise-icons";
import { exercises, type ExerciseId } from "@/lib/exercises";
import { cn } from "@/lib/utils";
import { Ground, SplitHead, wide } from "./layout";

const looks = [
  { card: "bg-ink text-cream", ink: "g", accent: "y" },
  { card: "bg-sky text-ink", ink: "k", accent: "y" },
  { card: "bg-cream text-ink", ink: "k", accent: "g" },
];
/** Which look each card takes, so no two neighbours match at four, two or three across. */
const order = [0, 1, 2, 1, 2, 0, 1, 2];
/** Water isn't yellow. */
const accents: Partial<Record<ExerciseId, string>> = { hydrate: "c" };

export function Exercises() {
  return (
    <Ground color="leaf" id="exercises" labelledBy="exercises-title">
      <div className={wide}>
        <SplitHead id="exercises-title" title="A break is more than looking away">
          Every break comes with something for your eyes to do, and a guide that shows you how. Longer ones get the rest
          of you out of the chair.
        </SplitHead>
        <ul className="mt-12 grid grid-cols-2 gap-3 sm:gap-4 lg:mt-16 lg:grid-cols-4 lg:gap-5">
          {exercises.map((e, i) => {
            const look = looks[order[i]];
            return (
              <li key={e.id} className={cn("group flex flex-col rounded-[10px] p-4 [--soft:76%] sm:min-h-[270px] sm:p-6 lg:min-h-[320px] lg:p-7", look.card)}>
                <div className="flex flex-col items-start justify-between gap-x-4 gap-y-4 sm:flex-row">
                  <DotLoop
                    frames={exerciseIcon(e.id, look.ink, accents[e.id] ?? look.accent)}
                    every={e.id === "movements" ? 170 : 240}
                    delay={i * 130}
                    className="block w-[104px] sm:w-[136px]"
                  />
                  <span className="text-[15.5px] leading-tight whitespace-nowrap text-current/72">
                    {e.longBreakOnly ? "Long breaks" : "Every break"}
                  </span>
                </div>
                <h3 className="display mt-auto pt-3 text-[clamp(25px,2.2vw,34px)] sm:pt-8 leading-[1.05] tracking-[-0.035em]">{e.name}</h3>
                <p className="mt-2 text-[16px] leading-[1.4] sm:text-[17px] lg:min-h-[2.8em] text-current/78">{e.summary}</p>
              </li>
            );
          })}
        </ul>
      </div>
    </Ground>
  );
}
