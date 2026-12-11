import { FireIcon, SparklesIcon, ViewIcon } from "@hugeicons/core-free-icons";
import { CountUp } from "@/components/motion/count-up";
import { AppIcon } from "@/components/ui/app-icon";
import { Icon } from "@/components/ui/icon";
import { categories, dayStats, formatMinutes, peakLabel, sampleDate, sampleDay, topApps } from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { RhythmRibbon } from "./rhythm-ribbon";

/** Sizes are in card units, a fraction of the card's width, so it scales like an image. */
const u = (n: number) => `calc(var(--u) * ${n})`;

/**
 * The taller phone layout. Wide cards switch below 672 px; square cards are
 * already compact and hold out until 448 px.
 */
const narrowClasses = {
  wide: {
    card: "@max-2xl/card:aspect-auto @max-2xl/card:[--u:calc(100cqw/640)]",
    stack: "@max-2xl/card:flex-col @max-2xl/card:items-start",
    number: "@max-2xl/card:text-[calc(var(--u)*128)]",
    labels: "@max-2xl/card:[--label-size:calc(var(--u)*18)]",
    hide: "@max-2xl/card:hidden",
    apps: "@max-2xl/card:grid-cols-1",
  },
  square: {
    card: "@max-md/card:aspect-auto @max-md/card:[--u:calc(100cqw/640)]",
    stack: "@max-md/card:flex-col @max-md/card:items-start",
    number: "@max-md/card:text-[calc(var(--u)*128)]",
    labels: "@max-md/card:[--label-size:calc(var(--u)*18)]",
    hide: "hidden", // two-hour labels at every size
    apps: "",
  },
} as const;

export type FocusCardFormat = "wide" | "square";
export type FocusCardTheme = "dark" | "light";

/** Card colors. Light sets the ribbon's own tokens too, so it stays light on a dark page. */
export const palettes: Record<FocusCardTheme, Record<string, string>> = {
  dark: {
    "--fc-bg": "#070B09",
    "--fc-strong": "#FFFFFF",
    "--fc-text": "rgb(255 255 255 / 0.9)",
    "--fc-muted": "rgb(255 255 255 / 0.6)",
    "--fc-faint": "rgb(255 255 255 / 0.45)",
    "--fc-track": "rgb(255 255 255 / 0.08)",
    "--fc-edge": "rgb(255 255 255 / 0.1)",
    "--fc-dot": "rgb(255 255 255 / 0.09)",
    "--fc-accent": "#5EEAD4",
    "--fc-flame": "#FB923C",
    "--fc-glow-a": "rgb(34 197 94 / 0.38)",
    "--fc-glow-b": "rgb(94 234 212 / 0.17)",
    "--fc-glow-c": "rgb(74 222 128 / 0.12)",
    "--fc-glow-d": "rgb(22 163 74 / 0.16)",
    "--fc-ring-track": "rgb(255 255 255 / 0.12)",
    "--ribbon-track": "rgb(255 255 255 / 0.06)",
    "--rest-edge": "rgb(94 234 212 / 0)",
    "--label-color": "rgb(255 255 255 / 0.45)",
  },
  light: {
    "--fc-bg": "#F5F9F6",
    "--fc-strong": "#07110B",
    "--fc-text": "rgb(7 17 11 / 0.88)",
    "--fc-muted": "rgb(7 17 11 / 0.6)",
    "--fc-faint": "rgb(7 17 11 / 0.46)",
    "--fc-track": "rgb(7 17 11 / 0.08)",
    "--fc-edge": "rgb(7 17 11 / 0.08)",
    "--fc-dot": "rgb(7 17 11 / 0.08)",
    "--fc-accent": "#0D9488",
    "--fc-flame": "#EA580C",
    "--fc-glow-a": "rgb(34 197 94 / 0.24)",
    "--fc-glow-b": "rgb(94 234 212 / 0.22)",
    "--fc-glow-c": "rgb(74 222 128 / 0.12)",
    "--fc-glow-d": "rgb(22 163 74 / 0.1)",
    "--fc-ring-track": "rgb(7 17 11 / 0.1)",
    "--ribbon-track": "rgb(7 17 11 / 0.06)",
    "--rest-edge": "rgb(13 148 136 / 0.55)",
    "--label-color": "rgb(7 17 11 / 0.45)",
  },
};

type FocusCardProps = {
  /** Wide is 1200 × 630, square is 1080 × 1080: the two sizes in the app's share sheet. */
  format?: FocusCardFormat;
  theme?: FocusCardTheme;
  /**
   * Reflow into a taller layout on narrow screens, so it stays legible on
   * phones. Turn off for thumbnails that should look exactly like the
   * exported image.
   */
  responsive?: boolean;
  /** Base delay for the entrance motion, in ms. */
  delay?: number;
  /** Keeps SVG gradient ids unique when more than one card is on the page. */
  id?: string;
  className?: string;
};

/**
 * The Focus Card: the image Eyezen draws when you click Share on the Today
 * page, shown here with the sample day.
 */
export function FocusCard({
  format = "wide",
  theme = "dark",
  responsive = true,
  delay = 0,
  id = "focus-card",
  className,
}: FocusCardProps) {
  const square = format === "square";
  const n = responsive ? narrowClasses[format] : null;
  const apps = topApps.slice(0, 3);

  return (
    <div className={cn("@container/card w-full", className)}>
      <article
        aria-label={`Sample Focus Card, ${square ? "square" : "wide"}, ${theme}`}
        className={cn(
          "relative isolate flex w-full flex-col overflow-hidden bg-[var(--fc-bg)] font-sans text-[var(--fc-text)]",
          theme === "dark" && "dark",
          square ? "aspect-square [--u:calc(100cqw/860)]" : "aspect-[1200/630] [--u:calc(100cqw/1200)]",
          n?.card,
        )}
        style={{ ...palettes[theme], borderRadius: u(28), padding: `${u(50)} ${u(64)} ${u(46)}` } as React.CSSProperties}
      >
        <Backdrop />

        <header className="m-fade flex items-center justify-between" style={{ "--d": `${delay}ms` } as React.CSSProperties}>
          <span className="flex items-center" style={{ gap: u(12) }}>
            {/* The icon has the macOS shadow margin built in, so it is drawn a little larger than it looks. */}
            <AppIcon className="-my-[calc(var(--u)*7)] -ml-[calc(var(--u)*7)] size-[calc(var(--u)*58)]" />
            <span className="font-medium tracking-[-0.02em] text-[var(--fc-strong)]" style={{ fontSize: u(30) }}>
              Eyezen
            </span>
          </span>
          <span className="text-[var(--fc-faint)]" style={{ fontSize: u(22) }}>
            {sampleDate.long}
          </span>
        </header>

        <div className="flex flex-1 flex-col justify-center">
          <div
            className={cn("m-rise flex flex-wrap items-baseline", n?.stack)}
            style={{ marginTop: u(30), columnGap: u(20), rowGap: u(4), "--d": `${delay + 80}ms` } as React.CSSProperties}
          >
            <CountUp
              value={dayStats.focus}
              format="duration"
              delay={delay + 150}
              duration={1800}
              className={cn(
                square ? "text-[calc(var(--u)*150)]" : "text-[calc(var(--u)*128)]",
                n?.number,
                // After the size classes: tailwind-merge drops a leading-* that comes before a text size.
                "leading-[0.9] font-medium tracking-[-0.055em] text-[var(--fc-strong)]",
              )}
            />
            <span className="text-[var(--fc-muted)]" style={{ fontSize: u(26) }}>
              focused today
            </span>
          </div>

          <ul
            className="m-rise flex flex-wrap items-center text-[var(--fc-muted)]"
            style={{ marginTop: u(24), columnGap: u(34), rowGap: u(10), fontSize: u(24), "--d": `${delay + 200}ms` } as React.CSSProperties}
          >
            <Stat icon={<Icon icon={ViewIcon} size={0} className="text-[var(--fc-accent)]" />}>
              <b className="font-normal text-[var(--fc-strong)]">{dayStats.breaksTaken}</b> breaks
            </Stat>
            <Stat icon={<MiniRing id={`${id}-ring`} value={dayStats.eyesRested} />}>
              <b className="font-normal text-[var(--fc-strong)]">{dayStats.eyesRested}%</b> eyes rested
            </Stat>
            <Stat icon={<Icon icon={FireIcon} size={0} className="text-[var(--fc-flame)]" />}>
              <b className="font-normal text-[var(--fc-strong)]">{dayStats.streakDays}-day</b> streak
            </Stat>
          </ul>

          <RhythmRibbon
            day={sampleDay}
            delay={delay + 320}
            duration={1500}
            className={cn(
              "[--label-gap:calc(var(--u)*10)] [--ribbon-gap:calc(var(--u)*2)] [--seg-r:calc(var(--u)*4)] [--tick-w:calc(var(--u)*4)]",
              square
                ? "[--label-size:calc(var(--u)*17)] [--ribbon-h:calc(var(--u)*44)] [--ribbon-r:calc(var(--u)*12)] [--tick-gap:calc(var(--u)*9)] [--tick-h:calc(var(--u)*13)]"
                : "[--label-size:calc(var(--u)*15)] [--ribbon-h:calc(var(--u)*34)] [--ribbon-r:calc(var(--u)*10)] [--tick-gap:calc(var(--u)*8)] [--tick-h:calc(var(--u)*11)]",
              n?.labels,
            )}
            oddLabelClassName={square ? "hidden" : n?.hide}
            style={{ marginTop: u(square ? 44 : 36) }}
          />

          <ul
            className={cn("grid", square ? "grid-cols-1" : "grid-cols-3", n?.apps)}
            style={{ marginTop: u(square ? 40 : 30), columnGap: u(40), rowGap: u(18) }}
          >
            {apps.map((app, i) => (
              <li key={app.app} className="m-rise" style={{ "--d": `${delay + 1020 + i * 90}ms` } as React.CSSProperties}>
                <div className="flex items-baseline justify-between" style={{ gap: u(12) }}>
                  <span className="text-[var(--fc-text)]" style={{ fontSize: u(22) }}>
                    {app.app}
                  </span>
                  <span className="tabular font-mono text-[var(--fc-muted)]" style={{ fontSize: u(19) }}>
                    {formatMinutes(app.minutes)}
                  </span>
                </div>
                <div className="overflow-hidden rounded-full bg-[var(--fc-track)]" style={{ marginTop: u(10), height: u(8) }}>
                  <div
                    className="m-grow-x h-full rounded-full"
                    style={
                      {
                        width: `${(app.minutes / apps[0].minutes) * 100}%`,
                        backgroundColor: categories[app.category].color,
                        boxShadow: theme === "dark" ? `0 0 ${u(14)} ${categories[app.category].color}66` : undefined,
                        "--d": `${delay + 1080 + i * 90}ms`,
                      } as React.CSSProperties
                    }
                  />
                </div>
              </li>
            ))}
          </ul>
        </div>

        <footer
          className={cn("m-fade flex items-center justify-between", n?.stack)}
          style={{ paddingTop: u(26), gap: u(14), "--d": `${delay + 1500}ms` } as React.CSSProperties}
        >
          <p className="flex items-center text-[var(--fc-text)]" style={{ fontSize: u(21), gap: u(10) }}>
            <Icon icon={SparklesIcon} size={0} className="shrink-0 text-[var(--fc-accent)] [height:calc(var(--u)*22)] [width:calc(var(--u)*22)]" />
            <span>
              Peak focus {peakLabel} · Longest streak {formatMinutes(dayStats.longest)}
            </span>
          </p>
          <p className="text-[var(--fc-faint)]" style={{ fontSize: u(19) }}>
            Eyezen for Mac
          </p>
        </footer>
      </article>
    </div>
  );
}

export function Backdrop() {
  return (
    <>
      {/* Soft green aurora */}
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 -z-10"
        style={{
          backgroundImage: [
            "radial-gradient(52% 78% at 88% -8%, var(--fc-glow-a), transparent 72%)",
            "radial-gradient(34% 56% at 104% 42%, var(--fc-glow-b), transparent 72%)",
            "radial-gradient(42% 60% at 58% -20%, var(--fc-glow-c), transparent 70%)",
            "radial-gradient(60% 56% at -6% 112%, var(--fc-glow-d), transparent 72%)",
          ].join(","),
        }}
      />
      {/* Faint dot grid, fading out toward the content */}
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 -z-10"
        style={{
          backgroundImage: `radial-gradient(circle, var(--fc-dot) ${u(1.4)}, transparent ${u(1.9)})`,
          backgroundSize: `${u(24)} ${u(24)}`,
          backgroundPosition: `${u(12)} ${u(12)}`,
          maskImage: "radial-gradient(90% 90% at 80% 10%, black 10%, transparent 75%)",
          WebkitMaskImage: "radial-gradient(90% 90% at 80% 10%, black 10%, transparent 75%)",
        }}
      />
      <div aria-hidden className="pointer-events-none absolute inset-0 rounded-[inherit] ring-1 ring-[var(--fc-edge)] ring-inset" />
    </>
  );
}

function Stat({ icon, children }: { icon: React.ReactNode; children: React.ReactNode }) {
  return (
    <li className="flex items-center whitespace-nowrap" style={{ gap: u(10) }}>
      <span className="grid place-items-center [&_svg]:h-[calc(var(--u)*24)] [&_svg]:w-[calc(var(--u)*24)]">{icon}</span>
      <span>{children}</span>
    </li>
  );
}

/** A tiny eye-score ring for the stats row. */
function MiniRing({ id, value }: { id: string; value: number }) {
  const c = 2 * Math.PI * 9;
  return (
    <svg viewBox="0 0 24 24" className="-rotate-90" aria-hidden>
      <defs>
        <linearGradient id={id} x1="0" y1="1" x2="1" y2="0">
          <stop offset="0" stopColor="#22C55E" />
          <stop offset="1" stopColor="#5EEAD4" />
        </linearGradient>
      </defs>
      <circle cx="12" cy="12" r="9" fill="none" stroke="var(--fc-ring-track)" strokeWidth="3.5" />
      <circle
        cx="12"
        cy="12"
        r="9"
        fill="none"
        stroke={`url(#${id})`}
        strokeWidth="3.5"
        strokeLinecap="round"
        strokeDasharray={c}
        strokeDashoffset={c * (1 - value / 100)}
      />
    </svg>
  );
}
