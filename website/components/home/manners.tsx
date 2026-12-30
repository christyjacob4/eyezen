import { DotPicture } from "@/components/dots/dot-picture";
import { BreakSettings } from "@/components/replicas/break-settings";
import { ProductScope } from "@/components/replicas/product-scope";
import { plot } from "@/lib/dots/rows";
import { cn } from "@/lib/utils";
import { Ground, SplitHead, wide } from "./layout";
import { Mark } from "./mark";

/** A big display and a laptop, both showing the same break: a ring closing round a dot. */
const displays = plot(70, 32, (x, y) => {
  const ring = (cx: number, cy: number, r: number) => {
    const away = Math.hypot(x - cx, y - cy);
    if (away < r * 0.3) return "y";
    const turn = (Math.atan2(x - cx, cy - y) / (Math.PI * 2) + 1) % 1;
    return Math.abs(away - r) < 0.9 && turn < 0.72 ? "c" : undefined;
  };
  const round = (x0: number, y0: number, x1: number, y1: number) =>
    x >= x0 && x <= x1 && y >= y0 && y <= y1 && !((x === x0 || x === x1) && (y === y0 || y === y1));
  if (round(0, 0, 39, 23)) return ring(19.5, 11.5, 7.6) ?? "k";
  if (x >= 16 && x <= 23 && y >= 24 && y <= 28) return "k";
  if (x >= 11 && x <= 28 && y >= 29 && y <= 30) return "k";
  if (round(46, 13, 67, 27)) return ring(56.5, 20, 4.4) ?? "k";
  if (y >= 29 && y <= 30 && x >= 43 && x <= 69) return "k";
});

const keys = [
  { does: "Take a break now", press: ["⌃", "⌥", "⌘", "B"] },
  { does: "Pause or resume", press: ["⌃", "⌥", "⌘", "P"] },
];

const card = "flex flex-col overflow-hidden rounded-[10px]";

function Words({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="mt-auto p-6 pt-8 lg:p-8">
      <h3 className="display text-[clamp(28px,2.25vw,36px)] leading-[1.05] tracking-[-0.035em]">{title}</h3>
      <p className="mt-3 max-w-[34em] soft text-[17px] leading-[1.42]">{children}</p>
    </div>
  );
}

export function Manners() {
  return (
    <Ground color="cream" id="manners" labelledBy="manners-title">
      <div className={wide}>
        <SplitHead id="manners-title" title="Firm about breaks, polite about timing">
          You get a word of warning, a way out when you really need one, and nothing left to type on once the break starts.
        </SplitHead>

        <div className="mt-12 grid gap-4 lg:mt-16 lg:grid-cols-12 lg:gap-6">
          <article className={cn(card, "bg-sky lg:col-span-7")}>
            <div className="flex flex-1 items-center px-6 pt-10 lg:px-14 lg:pt-14">
              <Notification />
            </div>
            <Words title="A heads-up first">
              A minute before each break, a notification lets you finish the thought, start early or snooze.
            </Words>
          </article>

          <article className={cn(card, "bg-ink text-cream lg:col-span-5")}>
            <div className="px-6 pt-10 lg:px-8 lg:pt-14">
              <ProductScope>
                <BreakSettings />
              </ProductScope>
            </div>
            <Words title="Snooze, within limits">
              You decide how many times. Strict mode, in Pro, takes Skip off the screen altogether.
            </Words>
          </article>

          <article className={cn(card, "bg-leaf [--soft:90%] lg:col-span-5")}>
            <div className="px-6 pt-10 lg:px-8 lg:pt-14">
              <DotPicture rows={displays} label="A break showing on a display and on the laptop beside it" />
            </div>
            <Words title="Every display at once">No second monitor to keep typing on. Even a very good one.</Words>
          </article>

          <article className={cn(card, "bg-pale lg:col-span-7")}>
            <ul className="flex flex-1 flex-col justify-center gap-6 px-6 pt-10 lg:px-14 lg:pt-14">
              {keys.map((k) => (
                <li key={k.does} className="flex flex-wrap items-center justify-between gap-x-6 gap-y-3">
                  <span className="text-[19px]">{k.does}</span>
                  <span className="flex gap-1.5" aria-label={`Control Option Command ${k.press[3]}`} role="img">
                    {k.press.map((key) => (
                      <kbd key={key} className="grid size-12 place-items-center rounded-[7px] bg-ink font-sans text-[20px] tracking-normal text-cream sm:size-14 sm:text-[22px]">
                        {key}
                      </kbd>
                    ))}
                  </span>
                </li>
              ))}
            </ul>
            <Words title="Hands stay on the keyboard">
              System-wide shortcuts that keep out of your editor&rsquo;s way, and actions for the Shortcuts app.
            </Words>
          </article>
        </div>

        <p className="mt-8 max-w-[52em] text-[17px] leading-[1.45] text-ink/75">
          It&rsquo;s a native SwiftUI app with no web views, and between timers it does almost nothing at all.
        </p>
      </div>
    </Ground>
  );
}

/** The app's notification, a minute before a break. */
function Notification() {
  return (
    <div aria-hidden className="mx-auto w-full max-w-[470px] rounded-[18px] bg-white/85 p-4 text-ink shadow-[0_18px_40px_-20px_rgb(23_33_28/0.5)]">
      <div className="flex gap-3.5">
        <Mark className="size-11" />
        <div className="min-w-0 flex-1">
          <div className="flex items-baseline justify-between gap-2">
            <p className="text-[17px] font-[550]">Break in 1 minute</p>
            <span className="text-[14px] text-ink/65">now</span>
          </div>
          <p className="mt-0.5 text-[16px] leading-snug text-ink/75">Wrap up your thought. Next: look into the distance.</p>
        </div>
      </div>
      <div className="mt-4 grid grid-cols-2 gap-2 text-center text-[15.5px]">
        <span className="rounded-[9px] bg-ink/[0.08] py-2.5">Start now</span>
        <span className="rounded-[9px] bg-ink/[0.08] py-2.5">Snooze 5 min</span>
      </div>
    </div>
  );
}
