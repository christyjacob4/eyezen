import { DotPicture } from "@/components/dots/dot-picture";
import { BreakSettings } from "@/components/replicas/break-settings";
import { ProductScope } from "@/components/replicas/product-scope";
import { plot } from "@/lib/dots/rows";
import { cn } from "@/lib/utils";
import { AwardsCard } from "./awards-card";
import { DayCard } from "./day-card";
import { HeadsUpCard } from "./heads-up";
import { Ground, SplitHead, wide } from "./layout";

/** A big display and a laptop, both showing the same break: the sun going down over the sea. */
const displays = plot(70, 32, (x, y) => {
  const sunset = (cx: number, sea: number, r: number) => {
    if (y < sea) return Math.hypot(x - cx, y - sea + 0.5) < r ? "y" : undefined;
    // The water, a broken line at a time, with the sun's light down the middle.
    const down = y - sea;
    if (down % 2) return undefined;
    if (Math.abs(x - cx) < r * (0.62 - down * 0.05)) return "y";
    return (x * 3 + down * 11) % 13 < 9 ? "s" : undefined;
  };
  const round = (x0: number, y0: number, x1: number, y1: number) =>
    x >= x0 && x <= x1 && y >= y0 && y <= y1 && !((x === x0 || x === x1) && (y === y0 || y === y1));
  if (round(0, 0, 39, 23)) return sunset(19.5, 14, 7.6) ?? "k";
  if (x >= 16 && x <= 23 && y >= 24 && y <= 28) return "k";
  if (x >= 11 && x <= 28 && y >= 29 && y <= 30) return "k";
  if (round(46, 13, 67, 27)) return sunset(56.5, 21, 4.4) ?? "k";
  if (y >= 29 && y <= 30 && x >= 43 && x <= 69) return "k";
});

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
          A little notice first, and a way out when you really need one.
        </SplitHead>

        <div className="mt-12 grid gap-4 lg:mt-16 lg:grid-cols-12 lg:gap-6">
          <HeadsUpCard />

          <article className={cn(card, "bg-ink text-cream lg:col-span-5")}>
            <div className="px-6 pt-10 lg:px-8 lg:pt-14">
              <ProductScope>
                <BreakSettings />
              </ProductScope>
            </div>
            <Words title="Snooze, within limits">
              You choose how many. With strict mode, breaks can&rsquo;t be skipped either.
            </Words>
          </article>

          <article className={cn(card, "bg-leaf [--soft:90%] lg:col-span-5")}>
            <div className="px-6 pt-10 lg:px-8 lg:pt-14">
              <DotPicture rows={displays} label="A break showing on a display and on the laptop beside it" />
            </div>
            <Words title="In sync on every display">The same scene, the same moment, on every screen.</Words>
          </article>

          <AwardsCard className="lg:col-span-7" />

          <DayCard />
        </div>
      </div>
    </Ground>
  );
}
