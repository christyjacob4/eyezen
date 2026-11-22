import { FireIcon, SparklesIcon, ViewIcon } from "@hugeicons/core-free-icons";
import { CountUp } from "@/components/motion/count-up";
import { Icon } from "@/components/ui/icon";
import { LogoMark } from "@/components/ui/logo";
import {
  categories,
  dayStats,
  formatMinutes,
  peakLabel,
  sampleDate,
  sampleDay,
  sampleWeek,
  topApps,
  weekStats,
} from "@/lib/sample-data";
import { cn } from "@/lib/utils";
import { HourLabels, RhythmRibbon } from "./rhythm-ribbon";

/** Sizes are in card units: 1/1200 of the card's width, so it scales like an image. */
const u = (n: number) => `calc(var(--u) * ${n})`;

type FocusCardProps = {
  variant?: "day" | "week";
  /**
   * Reflow into a taller layout when the card is narrower than 672 px, so it
   * stays legible on phones. Turn off for thumbnails that should look exactly
   * like the exported 1200 × 630 image.
   */
  responsive?: boolean;
  /** Base delay for the entrance motion, in ms. */
  delay?: number;
  /** Keeps SVG gradient ids unique when more than one card is on the page. */
  id?: string;
  className?: string;
};

/**
 * The Focus Card: the 1200 × 630 image Eyezen renders when you choose
 * "Share your day". Always dark, like the exported image.
 */
export function FocusCard({ variant = "day", responsive = true, delay = 0, id = "focus-card", className }: FocusCardProps) {
  const r = responsive;
  const week = variant === "week";

  return (
    <div className={cn("@container/card w-full", className)}>
      <article
        aria-label={week ? "Sample weekly Focus Card" : "Sample Focus Card for one day"}
        className={cn(
          "dark relative isolate flex aspect-[1200/630] w-full flex-col overflow-hidden bg-[#070B09] font-sans text-[#F1F5F2] [--u:calc(100cqw/1200)]",
          r && "@max-2xl/card:aspect-auto @max-2xl/card:[--u:calc(100cqw/640)]",
        )}
        style={{ borderRadius: u(28), padding: `${u(50)} ${u(64)} ${u(46)}` }}
      >
        <Backdrop />

        <header className="m-fade flex items-center justify-between" style={{ "--d": `${delay}ms` } as React.CSSProperties}>
          <span className="flex items-center" style={{ gap: u(14) }}>
            <LogoMark className="size-[calc(var(--u)*44)]" />
            <span className="font-medium tracking-[-0.02em]" style={{ fontSize: u(30) }}>
              Eyezen
            </span>
          </span>
          <span className="text-white/55" style={{ fontSize: u(22) }}>
            {week ? weekStats.range : sampleDate.long}
          </span>
        </header>

        <div
          className={cn("m-rise flex flex-wrap items-baseline", r && "@max-2xl/card:flex-col @max-2xl/card:items-start")}
          style={{ marginTop: u(34), columnGap: u(20), rowGap: u(4), "--d": `${delay + 80}ms` } as React.CSSProperties}
        >
          <CountUp
            value={week ? weekStats.focus : dayStats.focus}
            format="duration"
            delay={delay + 150}
            duration={1800}
            className="text-[calc(var(--u)*128)] leading-[0.9] font-medium tracking-[-0.055em] text-white"
          />
          <span className="text-white/60" style={{ fontSize: u(26) }}>
            {week ? "focused this week" : "focused today"}
          </span>
        </div>

        <ul
          className="m-rise flex flex-wrap items-center"
          style={{ marginTop: u(24), columnGap: u(34), rowGap: u(10), fontSize: u(24), "--d": `${delay + 200}ms` } as React.CSSProperties}
        >
          <Stat icon={<Icon icon={ViewIcon} size={0} className="text-[#5EEAD4]" />}>
            <b className="font-normal text-white">{week ? weekStats.breaksTaken : dayStats.breaksTaken}</b> breaks
          </Stat>
          <Stat icon={<MiniRing id={`${id}-ring`} value={week ? weekStats.eyesRested : dayStats.eyesRested} />}>
            <b className="font-normal text-white">{week ? weekStats.eyesRested : dayStats.eyesRested}%</b> eyes rested
          </Stat>
          <Stat icon={<Icon icon={FireIcon} size={0} className="text-[#FB923C]" />}>
            <b className="font-normal text-white">{dayStats.streakDays}-day</b> streak
          </Stat>
          {week && (
            <Stat icon={<span className="font-mono text-[#4ADE80]" style={{ fontSize: u(20) }}>↗</span>}>
              <b className="font-normal text-[#4ADE80]">+{weekStats.delta}%</b> vs last week
            </Stat>
          )}
        </ul>

        {week ? <WeekRibbons delay={delay + 320} responsive={r} /> : <DayBody delay={delay + 320} responsive={r} />}

        <footer
          className={cn("m-fade mt-auto flex items-center justify-between", r && "@max-2xl/card:flex-col @max-2xl/card:items-start")}
          style={{ paddingTop: u(26), gap: u(14), "--d": `${delay + 1500}ms` } as React.CSSProperties}
        >
          <p className="flex items-center text-white/80" style={{ fontSize: u(21), gap: u(10) }}>
            <Icon icon={SparklesIcon} size={0} className="shrink-0 text-[#5EEAD4] [height:calc(var(--u)*22)] [width:calc(var(--u)*22)]" />
            {week ? (
              <span>
                Best day {weekStats.bestDay} · {formatMinutes(weekStats.bestDayMinutes)}
              </span>
            ) : (
              <span>
                Peak focus {peakLabel} · Longest streak {formatMinutes(dayStats.longest)}
              </span>
            )}
          </p>
          <p className="text-white/45" style={{ fontSize: u(19) }}>
            Eyezen for Mac
          </p>
        </footer>
      </article>
    </div>
  );
}

function Backdrop() {
  return (
    <>
      {/* Soft green aurora */}
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 -z-10"
        style={{
          backgroundImage: [
            "radial-gradient(52% 78% at 88% -8%, rgb(34 197 94 / 0.38), transparent 72%)",
            "radial-gradient(34% 56% at 104% 42%, rgb(94 234 212 / 0.17), transparent 72%)",
            "radial-gradient(42% 60% at 58% -20%, rgb(74 222 128 / 0.12), transparent 70%)",
            "radial-gradient(60% 56% at -6% 112%, rgb(22 163 74 / 0.16), transparent 72%)",
          ].join(","),
        }}
      />
      {/* Faint dot grid, fading out toward the content */}
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 -z-10"
        style={{
          backgroundImage: `radial-gradient(circle, rgb(255 255 255 / 0.09) ${u(1.4)}, transparent ${u(1.9)})`,
          backgroundSize: `${u(24)} ${u(24)}`,
          backgroundPosition: `${u(12)} ${u(12)}`,
          maskImage: "radial-gradient(90% 90% at 80% 10%, black 10%, transparent 75%)",
          WebkitMaskImage: "radial-gradient(90% 90% at 80% 10%, black 10%, transparent 75%)",
        }}
      />
      <div aria-hidden className="pointer-events-none absolute inset-0 rounded-[inherit] ring-1 ring-white/10 ring-inset" />
    </>
  );
}

function Stat({ icon, children }: { icon: React.ReactNode; children: React.ReactNode }) {
  return (
    <li className="flex items-center whitespace-nowrap text-white/60" style={{ gap: u(10) }}>
      <span className="grid place-items-center [&_svg]:h-[calc(var(--u)*24)] [&_svg]:w-[calc(var(--u)*24)]">{icon}</span>
      <span>{children}</span>
    </li>
  );
}

/** A tiny eye-rest ring for the stats row. */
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
      <circle cx="12" cy="12" r="9" fill="none" stroke="rgb(255 255 255 / 0.12)" strokeWidth="3.5" />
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

const ribbonVars =
  "[--ribbon-h:calc(var(--u)*34)] [--ribbon-r:calc(var(--u)*10)] [--tick-w:calc(var(--u)*4)] [--tick-h:calc(var(--u)*11)] [--tick-gap:calc(var(--u)*8)] [--label-size:calc(var(--u)*15)] [--label-gap:calc(var(--u)*10)] [--ribbon-gap:calc(var(--u)*2)] [--seg-r:calc(var(--u)*4)] [--label-color:rgb(255_255_255/0.45)]";

function DayBody({ delay, responsive }: { delay: number; responsive: boolean }) {
  const apps = topApps.slice(0, 3);
  const max = apps[0].minutes;

  return (
    <>
      <RhythmRibbon
        day={sampleDay}
        delay={delay}
        duration={1500}
        className={cn(ribbonVars, responsive && "@max-2xl/card:[--label-size:calc(var(--u)*18)]")}
        oddLabelClassName={responsive ? "@max-2xl/card:hidden" : undefined}
        style={{ marginTop: u(36) }}
      />

      <ul
        className={cn("grid grid-cols-3", responsive && "@max-2xl/card:grid-cols-1")}
        style={{ marginTop: u(30), columnGap: u(40), rowGap: u(18) }}
      >
        {apps.map((app, i) => (
          <li key={app.app} className="m-rise" style={{ "--d": `${delay + 700 + i * 90}ms` } as React.CSSProperties}>
            <div className="flex items-baseline justify-between" style={{ gap: u(12) }}>
              <span className="text-white/90" style={{ fontSize: u(22) }}>
                {app.app}
              </span>
              <span className="tabular font-mono text-white/55" style={{ fontSize: u(19) }}>
                {formatMinutes(app.minutes)}
              </span>
            </div>
            <div className="overflow-hidden rounded-full bg-white/[0.08]" style={{ marginTop: u(10), height: u(8) }}>
              <div
                className="m-grow-x h-full rounded-full"
                style={
                  {
                    width: `${(app.minutes / max) * 100}%`,
                    backgroundColor: categories[app.category].color,
                    boxShadow: `0 0 ${u(14)} ${categories[app.category].color}66`,
                    "--d": `${delay + 760 + i * 90}ms`,
                  } as React.CSSProperties
                }
              />
            </div>
          </li>
        ))}
      </ul>
    </>
  );
}

function WeekRibbons({ delay, responsive }: { delay: number; responsive: boolean }) {
  return (
    <div style={{ marginTop: u(30) }}>
      <ul className="flex flex-col" style={{ gap: u(4) }}>
        {sampleWeek.map((d, i) => {
          const total = d.data.segments.reduce((sum, s) => sum + s.end - s.start, 0);
          return (
            <li key={d.day} className="grid items-end" style={{ gridTemplateColumns: `${u(58)} minmax(0,1fr) ${u(96)}`, columnGap: u(16) }}>
              <span className={cn("font-mono leading-none", i === 6 ? "text-white" : "text-white/50")} style={{ fontSize: u(16), paddingBottom: u(1) }}>
                {d.day}
              </span>
              <RhythmRibbon
                day={d.data}
                labels={false}
                delay={delay + i * 110}
                duration={1100}
                label={`${d.dayLong}: ${total ? formatMinutes(total) : "no focus"}`}
                className="[--ribbon-h:calc(var(--u)*13)] [--ribbon-r:calc(var(--u)*5)] [--tick-w:calc(var(--u)*3)] [--tick-h:calc(var(--u)*5)] [--tick-gap:calc(var(--u)*3)] [--ribbon-gap:calc(var(--u)*1.5)] [--seg-r:calc(var(--u)*2)]"
              />
              <span
                className={cn("tabular text-right font-mono leading-none", i === 6 ? "text-white" : "text-white/55")}
                style={{ fontSize: u(16), paddingBottom: u(1) }}
              >
                {total ? formatMinutes(total) : "—"}
              </span>
            </li>
          );
        })}
      </ul>
      <div className="grid" style={{ gridTemplateColumns: `${u(58)} minmax(0,1fr) ${u(96)}`, columnGap: u(16), marginTop: u(10) }}>
        <span />
        <HourLabels
          className={cn(
            "[--label-size:calc(var(--u)*14)] [--label-color:rgb(255_255_255/0.4)]",
            responsive && "@max-2xl/card:[--label-size:calc(var(--u)*17)]",
          )}
          sparseLabelClassName={responsive ? "@max-2xl/card:hidden" : undefined}
        />
      </div>
    </div>
  );
}
