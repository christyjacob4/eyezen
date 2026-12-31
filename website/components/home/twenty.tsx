import Link from "next/link";
import { ArrowRight02Icon } from "@hugeicons/core-free-icons";
import { CopyCommand } from "@/components/home/copy-command";
import { DotPicture } from "@/components/dots/dot-picture";
import { Icon } from "@/components/ui/icon";
import faraway from "@/lib/dots/pictures/faraway.json";
import { plot } from "@/lib/dots/rows";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";
import { CenterHead, Ground, wide } from "./layout";
import { EyePicture, TimerPicture } from "./twenty-pictures";

const steps = [
  {
    title: "Every 20 minutes",
    text: "The timer lives in your menu bar and counts down while you work.",
    color: "bg-leaf [--soft:90%]",
    picture: <TimerPicture />,
  },
  {
    title: "Look 20 feet away",
    text: "About 6 metres. A window is best, but the far wall will do.",
    color: "bg-sky",
    picture: <DotPicture rows={faraway.rows} />,
  },
  {
    title: "For 20 seconds",
    text: "A guide keeps time on every display, then you’re back where you were.",
    color: "bg-cream",
    picture: <EyePicture />,
  },
];

const rhythms = [
  { name: "Eye Care", text: "20 minutes, then 20 seconds", focus: 20, rest: 1 / 3 },
  { name: "Pomodoro", text: "25 and 5, and 15 every fourth round", focus: 25, rest: 5 },
  { name: "Deep Work", text: "50 minutes, then a proper 10", focus: 50, rest: 10 },
  { name: "Custom", text: "Your own numbers, like 35 and 5", focus: 35, rest: 5 },
];

/** An hour, a dot a minute: work in green, rest in yellow. */
function hour(focus: number, rest: number) {
  return plot(20, 3, (x, y) => {
    const minute = y * 20 + x;
    // A 20-second break doesn't take up a minute, so it marks the one it falls in.
    if (rest < 1) return minute % focus === focus - 1 ? "y" : "g";
    return minute % (focus + rest) >= focus ? "y" : "g";
  });
}

export function Twenty() {
  return (
    <Ground color="ink" id="how" labelledBy="how-title" className="pt-8 sm:pt-9 lg:pt-9">
      <div className={cn(wide, "flex flex-col items-center gap-x-8 gap-y-4 text-center lg:flex-row lg:justify-center")}>
        <p className="text-[17px] leading-snug text-cream/72">Free for {site.requirement}, with no account</p>
        <CopyCommand />
      </div>

      <div className={cn(wide, "mt-24 sm:mt-32 lg:mt-[132px]")}>
        <CenterHead id="how-title" title={<>Twenty, twenty, twenty</>}>
          The 20-20-20 rule is easy. Remembering it while you&rsquo;re deep in something isn&rsquo;t, so your Mac does it for you.
        </CenterHead>

        <ol className="mt-12 grid gap-4 sm:mt-14 md:grid-cols-3 lg:gap-6">
          {steps.map((step) => (
            <li key={step.title} className={cn("flex flex-col rounded-[10px] text-ink", step.color)}>
              <div className="px-[9%] pt-[11%] pb-[9%]">{step.picture}</div>
              <div className="mt-auto px-6 pb-8 lg:px-8 lg:pb-10">
                <h3 className="display text-[clamp(28px,2.25vw,36px)] leading-[1.05] tracking-[-0.035em]">{step.title}</h3>
                <p className="mt-3 max-w-[27em] soft text-[17px] leading-[1.42]">{step.text}</p>
              </div>
            </li>
          ))}
        </ol>

        <div className="mt-20 grid gap-x-10 gap-y-3 lg:mt-24 lg:grid-cols-[minmax(0,1.72fr)_minmax(0,1fr)]">
          <h3 className="display text-[clamp(30px,2.7vw,44px)] leading-[1.04]">Or work to another rhythm</h3>
          <p className="text-[17px] leading-[1.45] text-cream/72 lg:pt-1.5">
            Each picture is an hour, and each dot is a minute. The yellow ones are yours.
          </p>
        </div>
        <ul className="mt-9 grid gap-x-10 gap-y-10 sm:grid-cols-2 xl:grid-cols-4">
          {rhythms.map((r) => (
            <li key={r.name}>
              <DotPicture rows={hour(r.focus, r.rest)} size={0.72} />
              <p className="mt-5 text-[18px]">{r.name}</p>
              <p className="mt-1 text-[16px] leading-snug text-cream/72">{r.text}</p>
            </li>
          ))}
        </ul>

        <div className="mt-14 flex flex-wrap items-center justify-between gap-x-10 gap-y-3 border-t border-cream/20 pt-7">
          <p className="max-w-[46em] text-[17px] leading-[1.45] text-cream/72">
            Does it work? The evidence for breaks is real but modest, and we&rsquo;ve read it so you don&rsquo;t have to.
          </p>
          <Link href="/research" className="group inline-flex min-h-11 items-center gap-3 text-[18px] text-sun">
            Read the research
            <Icon icon={ArrowRight02Icon} size={20} className="transition-transform duration-200 group-hover:translate-x-0.5 motion-reduce:transition-none" />
          </Link>
        </div>
      </div>
    </Ground>
  );
}
