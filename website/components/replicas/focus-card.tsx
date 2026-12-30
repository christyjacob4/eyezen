import { EyeIcon, FireIcon, Leaf01Icon } from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";
import { DurationCountUp } from "@/components/motion/count-up";
import { AppIcon } from "@/components/ui/app-icon";
import { Icon } from "@/components/ui/icon";
import { categories, dayStats, formatMinutes, peakLabel, sampleDate, sampleDay, topApps } from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { DotBar, Grass } from "./app-dots";
import { AppGlyph, type AppName } from "./app-glyph";
import { RhythmRibbon } from "./rhythm-ribbon";

/** Sizes are in card units, a fraction of the card's width, so it scales like an image. */
const u = (n: number) => `calc(var(--u) * ${n})`;

/**
 * The taller phone layout. Wide cards switch below 672 px; square cards are
 * already compact and hold out until 448 px.
 */
const narrow = {
  wide: {
    card: "@max-2xl/card:aspect-auto @max-2xl/card:[--u:calc(100cqw/640)] @max-2xl/card:[--big:calc(var(--u)*140)] @max-2xl/card:[--side:calc(var(--u)*44)]",
    stack: "@max-2xl/card:flex-col @max-2xl/card:items-stretch",
    apps: "@max-2xl/card:w-full",
    labels: "@max-2xl/card:[--label-size:calc(var(--u)*18)]",
    hide: "@max-2xl/card:hidden",
  },
  square: {
    card: "@max-md/card:aspect-auto @max-md/card:[--u:calc(100cqw/640)] @max-md/card:[--big:calc(var(--u)*140)] @max-md/card:[--side:calc(var(--u)*44)]",
    stack: "",
    apps: "",
    labels: "@max-md/card:[--label-size:calc(var(--u)*18)]",
    hide: "hidden", // two-hour labels at every size
  },
} as const;

const glyphs: Record<string, AppName> = { Xcode: "xcode", Chrome: "chrome", Figma: "figma" };

export type FocusCardFormat = "wide" | "square";
export type FocusCardTheme = "dark" | "light";

/** The pictures' colours: ink or cream, with a strip of grass. */
export const palettes: Record<FocusCardTheme, Record<string, string>> = {
  dark: {
    "--fc-bg": "#17211c",
    "--fc-text": "#fff9ec",
    "--fc-muted": "rgb(255 249 236 / 0.74)",
    "--fc-track": "rgb(255 249 236 / 0.24)",
    "--fc-accent": "#25b35f",
    "--fc-break": "#ffdc3d",
    "--fc-grass": "#1c7343",
    "--fc-ground": "#25b35f",
  },
  light: {
    "--fc-bg": "#fff9ec",
    "--fc-text": "#17211c",
    "--fc-muted": "rgb(23 33 28 / 0.74)",
    "--fc-track": "rgb(23 33 28 / 0.22)",
    "--fc-accent": "#119149",
    "--fc-break": "#e0a800",
    "--fc-grass": "#25b35f",
    "--fc-ground": "#119149",
  },
};

type FocusCardProps = {
  /** Wide is 1200 × 630, square is 1080 × 1080: the two sizes in the app's share sheet. */
  format?: FocusCardFormat;
  theme?: FocusCardTheme;
  className?: string;
};

/**
 * The Focus Card: the image Eyezen draws when you click Share on the Today
 * page, shown here with the sample day.
 */
export function FocusCard({ format = "wide", theme = "dark", className }: FocusCardProps) {
  const square = format === "square";
  const n = narrow[format];
  const apps = topApps.slice(0, 3);

  return (
    <div className={cn("@container/card w-full", className)}>
      <article
        aria-label={`Sample Focus Card, ${square ? "square" : "wide"}, ${theme}`}
        className={cn(
          "relative isolate flex w-full flex-col overflow-hidden bg-[var(--fc-bg)] text-[var(--fc-text)] [--label-color:var(--fc-muted)]",
          square
            ? "aspect-square [--big:calc(var(--u)*168)] [--side:calc(var(--u)*68)] [--u:calc(100cqw/1080)]"
            : "aspect-[1200/630] [--big:calc(var(--u)*125)] [--side:calc(var(--u)*60)] [--u:calc(100cqw/1200)]",
          n.card,
        )}
        style={{ ...palettes[theme], borderRadius: u(12), padding: `${u(square ? 68 : 46)} var(--side) calc(5.8cqw + ${u(square ? 44 : 38)})` } as React.CSSProperties}
      >
        <CardHeader size={square ? 32 : 29} date={sampleDate.long} />

        <div className="flex flex-1 flex-col justify-around" style={{ paddingBlock: u(24), rowGap: u(30) }}>
          <div className={cn("flex", square ? "flex-col" : "items-start justify-between", n.stack)} style={{ gap: u(40) }}>
            <div>
              <p className="text-[var(--fc-muted)]" style={{ fontSize: u(square ? 22 : 20) }}>
                Focused today
              </p>
              <DurationCountUp
                value={dayStats.focus}
                className="app-title block text-[length:var(--big)] leading-[1.14]"
                unitClassName="text-[0.45em] opacity-70"
              />
              <ul className="flex flex-wrap items-baseline" style={{ marginTop: u(12), columnGap: u(32), rowGap: u(8) }}>
                <Stat icon={Leaf01Icon} color="var(--fc-break)" value={String(dayStats.breaksTaken)} label="breaks" />
                <Stat icon={EyeIcon} color="var(--fc-accent)" value={`${dayStats.eyesRested}%`} label="eyes rested" />
                <Stat icon={FireIcon} color="var(--fc-break)" value={String(dayStats.streakDays)} label="day streak" />
              </ul>
            </div>
            <div className={cn("shrink-0", square ? "order-last" : "w-[calc(var(--u)*380)]", n.apps)}>
              <p className="text-[var(--fc-muted)]" style={{ fontSize: u(square ? 20 : 17) }}>
                Top apps
              </p>
              <ul style={{ marginTop: u(16), display: "grid", rowGap: u(16) }}>
                {apps.map((app) => (
                  <li key={app.app} className="flex items-center" style={{ gap: u(12) }}>
                    <AppGlyph app={glyphs[app.app]} size={u(square ? 38 : 32)} className="rounded-[24%]" />
                    <div className="min-w-0 flex-1">
                      <p className="flex items-baseline justify-between font-medium" style={{ fontSize: u(square ? 20 : 17) }}>
                        {app.app}
                        <span className="tabular text-[0.88em] text-[var(--fc-muted)]">{formatMinutes(app.minutes)}</span>
                      </p>
                      <div style={{ marginTop: u(5) }}>
                        <DotBar fraction={app.minutes / apps[0].minutes} count={square ? 70 : 33} color={categories[app.category].color} unlit="var(--fc-track)" />
                      </div>
                    </div>
                  </li>
                ))}
              </ul>
            </div>
          </div>

          <RhythmRibbon
            day={sampleDay}
            columns={square ? 108 : 144}
            rows={5}
            unlit="var(--fc-track)"
            tick="var(--fc-break)"
            className={cn("[--label-gap:calc(var(--u)*8)] [--label-size:calc(var(--u)*14)]", n.labels)}
            oddLabelClassName={n.hide}
          />
        </div>

        <footer className={cn("flex items-baseline justify-between font-medium", n.stack)} style={{ gap: u(8), fontSize: u(square ? 17 : 15) }}>
          <p>
            Peak focus {peakLabel} · Longest focus {formatMinutes(dayStats.longest)}
          </p>
          <p className="text-[0.92em] text-[var(--fc-muted)]">Eyezen for Mac</p>
        </footer>
        <Grass color="var(--fc-grass)" ground="var(--fc-ground)" className="absolute inset-x-0 bottom-0 -z-10" />
      </article>
    </div>
  );
}

/** The icon, the name and the day, at the top of both pictures. */
export function CardHeader({ size, date }: { size: number; date: string }) {
  return (
    <header className="flex items-center justify-between" style={{ gap: u(12) }}>
      <span className="flex items-center" style={{ gap: u(10) }}>
        {/* The icon has the macOS shadow margin built in, so it is drawn a little larger than it looks. */}
        <AppIcon className="-my-[calc(var(--u)*6)] -ml-[calc(var(--u)*5)] size-[calc(var(--u)*50)]" />
        <span className="app-title leading-none" style={{ fontSize: u(size) }}>
          Eyezen
        </span>
      </span>
      <span className="text-right font-medium text-[var(--fc-muted)]" style={{ fontSize: u(18) }}>
        {date}
      </span>
    </header>
  );
}

function Stat({ icon, color, value, label }: { icon: IconSvgElement; color: string; value: string; label: string }) {
  return (
    <li className="flex items-baseline whitespace-nowrap" style={{ gap: u(7) }}>
      <span className="self-center" style={{ color }}>
        <Icon icon={icon} size={0} strokeWidth={2.4} className="h-[calc(var(--u)*20)] w-[calc(var(--u)*20)]" />
      </span>
      <span className="app-title tabular leading-none" style={{ fontSize: u(29) }}>
        {value}
      </span>
      <span className="font-medium text-[var(--fc-muted)]" style={{ fontSize: u(16) }}>
        {label}
      </span>
    </li>
  );
}
