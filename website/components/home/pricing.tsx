import Link from "next/link";
import { DotPicture } from "@/components/dots/dot-picture";
import { plot } from "@/lib/dots/rows";
import { freeFeatures, proFeatures } from "@/lib/pro";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";
import { BuyCta, DownloadCta } from "./cta";
import { Ground, SplitHead, wide } from "./layout";

const WEEKS = 53;
/** A year ending today, a week per column: 365 days, with the corners that aren't this year left out. */
const isDay = (x: number, y: number) => {
  const day = x * 7 + y - 3;
  return day >= 0 && day < 365;
};
const isLastWeek = (x: number, y: number) => x * 7 + y - 3 >= 358;

/** A year of days. The free app shows the last seven of them, Pro all of them. */
function Year({ pro = false }: { pro?: boolean }) {
  // Weekends and the odd quiet day come out darker, as they do in Your Year.
  const quiet = (x: number, y: number) => y > 4 ? (x * 5 + y) % 4 > 0 : (x * 7 + y * 13) % 11 === 0;
  const kept = plot(WEEKS, 7, (x, y) => (isDay(x, y) && (pro || isLastWeek(x, y)) ? (!pro ? "k" : quiet(x, y) ? "d" : "g") : undefined));
  const past = plot(WEEKS, 7, (x, y) => (isDay(x, y) && !pro && !isLastWeek(x, y) ? "k" : undefined));
  return (
    <DotPicture rows={kept} size={0.74}>
      <g opacity=".3">
        {past.map((row, y) => (
          <path key={y} d={`M${row.indexOf("k") + 0.5} ${y + 0.5}h${row.lastIndexOf("k") - row.indexOf("k")}.01`} stroke="var(--ink)" strokeWidth=".24" strokeLinecap="round" strokeDasharray="0 1" />
        ))}
      </g>
    </DotPicture>
  );
}

function Plan({
  name,
  pro = false,
  days,
  price,
  per,
  items,
  note,
  children,
}: {
  name: string;
  pro?: boolean;
  days: string;
  price: string;
  per: string;
  items: { title: string; text?: string }[];
  note?: React.ReactNode;
  children: React.ReactNode;
}) {
  return (
    <article className={cn("flex flex-col rounded-[10px] p-6 sm:p-8 lg:p-10", pro ? "bg-ink text-cream" : "ring-1 ring-ink/25 ring-inset")}>
      <h3 className="text-[20px] leading-tight">{name}</h3>
      <div className="mt-7">
        <Year pro={pro} />
      </div>
      <p className="mt-5 text-[17px] text-current/75">{days}</p>
      <p className="mt-7 flex items-baseline gap-3.5">
        <span className="display text-[clamp(56px,4.4vw,72px)] leading-none">{price}</span>
        <span className="text-[17px] text-current/75">{per}</span>
      </p>
      <div className="mt-7">{children}</div>
      <ul className="mt-8 space-y-3.5 border-t border-current/20 pt-8 text-[17px] leading-[1.4]">
        {items.map((item) => (
          <li key={item.title} className="flex gap-4">
            <span className={cn("mt-[0.45em] size-[9px] shrink-0 rounded-full", pro ? "bg-sun" : "bg-leaf")} />
            <span>
              {item.title}
              {item.text && <span className="mt-0.5 block text-[16px] text-current/72">{item.text}</span>}
            </span>
          </li>
        ))}
      </ul>
      {note && <div className="mt-auto pt-10">{note}</div>}
    </article>
  );
}

export function Pricing({
  title = (
    <>
      Free to use.
      <br />
      Pro is {site.pro.price}, once.
    </>
  ),
  text = "Breaks, exercises and Smart Pause are free for as long as you like. Every download also comes with a free week of Pro, so you can see if you’d miss it.",
  linkToPro = true,
}: {
  title?: React.ReactNode;
  text?: React.ReactNode;
  linkToPro?: boolean;
}) {
  return (
    <Ground color="cream" id="pricing" labelledBy="pricing-title">
      <div className={wide}>
        <SplitHead id="pricing-title" title={title}>
          {text}
        </SplitHead>
        <div className="mt-12 grid gap-4 lg:mt-16 lg:grid-cols-2 lg:gap-6">
          <Plan name="Free" days="Your last 7 days" price="$0" per="for good" items={freeFeatures.map((f) => ({ title: f }))}
            note={
              <p className="rounded-[8px] bg-sky px-5 py-5 text-[17px] leading-[1.42] sm:px-6">
                Your first week includes all of Pro, with no key to paste. After that, Pro features lock until you buy it. Nothing you&rsquo;ve
                recorded is lost, and it all comes back when you do.
              </p>
            }
          >
            <DownloadCta wide>Download free</DownloadCta>
          </Plan>
          <Plan
            pro
            name="Eyezen Pro"
            days="Every day you’ve recorded"
            price={site.pro.price}
            per="once, with every future update"
            items={[{ title: "Everything in Free" }, ...proFeatures.map((f) => ({ title: f.title, text: f.blurb }))]}
          >
            <BuyCta wide />
          </Plan>
        </div>
        {linkToPro && (
          <p className="mt-6 text-right text-[17px]">
            <Link href="/pro" className="inline-flex min-h-11 items-center underline decoration-ink/35 underline-offset-[5px] transition-colors hover:decoration-ink">
              More about Eyezen Pro
            </Link>
          </p>
        )}
      </div>
    </Ground>
  );
}
