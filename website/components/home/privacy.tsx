import { DotPicture } from "@/components/dots/dot-picture";
import badge from "@/lib/dots/pictures/badge.json";
import eraser from "@/lib/dots/pictures/eraser.json";
import padlock from "@/lib/dots/pictures/padlock.json";
import type { Rows } from "@/lib/dots/rows";
import { cn } from "@/lib/utils";
import { Ground, SplitHead, wide } from "./layout";

const cards = [
  { title: "What you did today never leaves your Mac", color: "bg-leaf", rows: padlock.rows, width: "w-[64%]" },
  { title: "There’s no account, so we don’t know who you are", color: "bg-sky", rows: badge.rows, width: "w-[53%]" },
  { title: "One click wipes your whole history", color: "bg-cream", rows: eraser.rows, width: "w-[72%]" },
];

const small: { title: string; text: string; icon: Rows }[] = [
  {
    title: "No telemetry",
    text: "No analytics and no usage pings.",
    icon: ["g.......g", ".g.....g.", "..g...g..", "...g.g...", "....y....", "...g.g...", "..g...g..", ".g.....g.", "g.......g"],
  },
  {
    title: "Sites, not pages",
    text: "It saves the domain, never the address.",
    icon: ["...sss...", ".ss.s.ss.", ".s..s..s.", "s...s...s", "sssyyysss", "s...s...s", ".s..s..s.", ".ss.s.ss.", "...sss..."],
  },
  {
    title: "Leave any app out",
    text: "Excluded apps aren’t recorded at all.",
    icon: ["ggg...ggg", "g.g...g.g", "ggg...ggg", ".........", ".........", ".........", "ggg...yyy", "g.g......", "ggg...yyy"],
  },
  {
    title: "Take it with you",
    text: "Export to CSV or JSON, with Pro.",
    icon: ["....y....", "...yyy...", "..y.y.y..", "....y....", "....y....", "s...y...s", "s.......s", "s.......s", "sssssssss"],
  },
];

export function Privacy() {
  return (
    <Ground color="ink" id="privacy" labelledBy="privacy-title">
      <div className={wide}>
        <SplitHead id="privacy-title" title="Your day stays on your Mac">
          Keeping track of your day is only worth it if you can trust where it goes. It goes nowhere. We don&rsquo;t have
          a server to send it to.
        </SplitHead>

        <ul className="mt-12 grid gap-4 md:grid-cols-3 lg:mt-16 lg:gap-6">
          {cards.map((card) => (
            <li key={card.title} className={cn("flex flex-col rounded-[10px] text-ink", card.color)}>
              <div className="flex aspect-[1/0.98] items-center justify-center pt-6">
                <DotPicture rows={card.rows} size={0.84} className={cn(card.width, "max-h-full")} />
              </div>
              <h3 className="display mt-auto max-w-[13em] px-6 pt-4 pb-8 text-[clamp(27px,2.2vw,35px)] leading-[1.06] tracking-[-0.035em] lg:px-8 lg:pb-9">
                {card.title}
              </h3>
            </li>
          ))}
        </ul>

        <ul className="mt-12 grid gap-x-8 gap-y-9 sm:grid-cols-2 xl:grid-cols-4">
          {small.map((point) => (
            <li key={point.title} className="flex items-start gap-5">
              <DotPicture rows={point.icon} size={0.88} className="w-[58px] shrink-0" />
              <div>
                <h3 className="text-[18px] leading-tight">{point.title}</h3>
                <p className="mt-1 text-[16px] leading-snug text-cream/72">{point.text}</p>
              </div>
            </li>
          ))}
        </ul>

        <p className="mt-12 border-t border-cream/20 pt-7 text-[17px] leading-[1.45] text-cream/72">
          Eyezen goes online for two things only: to check a Pro license key, and to fetch a site&rsquo;s icon from that site.
        </p>
      </div>
    </Ground>
  );
}
