import { Sun03Icon } from "@hugeicons/core-free-icons";
import { AppIcon } from "@/components/ui/app-icon";
import { Icon } from "@/components/ui/icon";
import { categories, formatMinutes } from "@/lib/sample-data";
import {
  type DayPrint,
  PRINT_HOURS,
  printAxisLabel,
  printCategoryColor,
  printHourName,
  printLevel,
  printStrength,
  withAlpha,
} from "@/lib/sample-prints";
import { cn } from "@/lib/utils";
import { AppGlyph, type AppName } from "./app-glyph";
import { Backdrop, type FocusCardFormat, type FocusCardTheme, palettes } from "./focus-card";

/** Sizes are in card units, a fraction of the card's width, so it scales like the exported image. */
const u = (n: number) => `calc(var(--u) * ${n})`;

const glyphs: Record<string, AppName> = {
  Xcode: "xcode",
  Chrome: "chrome",
  Safari: "safari",
  Ghostty: "ghostty",
  Slack: "slack",
  Figma: "figma",
  Notion: "notion",
};

const columns = Array.from({ length: PRINT_HOURS }, (_, i) => i);

/**
 * The exported picture's proportions, as custom properties the pieces below read.
 * On a phone the card grows taller instead of shrinking: the type is set larger,
 * the numbers sit two by two, and each row's label moves above its cells, so the
 * cells get the card's whole width. The wide card switches below 672 px; the
 * square one is already compact and holds out until 448 px.
 */
const formatClasses = {
  wide: cn(
    "aspect-[1200/630] [--u:calc(100cqw/1200)] [--label:calc(var(--u)*240)] [--pad:calc(var(--u)*46)_calc(var(--u)*60)]",
    "@max-2xl/card:aspect-auto @max-2xl/card:[--u:calc(100cqw/420)] @max-2xl/card:[--pad:calc(var(--u)*30)]",
    "@max-2xl/card:[--cols:repeat(24,minmax(0,1fr))] @max-2xl/card:[--label-col:1/-1] @max-2xl/card:[--label-top:calc(var(--u)*7)]",
    "@max-2xl/card:[--spacer:none] @max-2xl/card:[--stat-cols:repeat(2,minmax(0,1fr))] @max-2xl/card:[--cell-gap:calc(var(--u)*3)] @max-2xl/card:[--label-pad:0px]",
  ),
  square: cn(
    "aspect-square [--u:calc(100cqw/1080)] [--label:calc(var(--u)*236)] [--pad:calc(var(--u)*68)_calc(var(--u)*72)]",
    "@max-md/card:aspect-auto @max-md/card:[--u:calc(100cqw/420)] @max-md/card:[--pad:calc(var(--u)*30)]",
    "@max-md/card:[--cols:repeat(24,minmax(0,1fr))] @max-md/card:[--label-col:1/-1] @max-md/card:[--label-top:calc(var(--u)*7)]",
    "@max-md/card:[--spacer:none] @max-md/card:[--stat-cols:repeat(2,minmax(0,1fr))] @max-md/card:[--cell-gap:calc(var(--u)*3)] @max-md/card:[--label-pad:0px]",
    "@max-md/card:[--big:calc(var(--u)*84)]",
  ),
} as const;

/**
 * The day print as the app shares it: the day's numbers over its print. The
 * hours run across from 5 AM, the day's top apps run down, and each cell is
 * brighter the more of that hour the app had.
 */
export function DayPrintCard({
  print,
  date,
  number,
  format = "wide",
  theme = "dark",
  className,
}: {
  print: DayPrint;
  /** "Sunday, 22 November" */
  date: string;
  /** Which day of the collection this is. */
  number: number | null;
  format?: FocusCardFormat;
  theme?: FocusCardTheme;
  className?: string;
}) {
  const square = format === "square";
  return (
    <div className={cn("@container/card w-full", className)}>
      <article
        aria-label={`Sample day print for ${date}, ${square ? "square" : "wide"}, ${theme}`}
        className={cn(
          "relative isolate flex w-full flex-col overflow-hidden bg-[var(--fc-bg)] font-sans text-[var(--fc-text)]",
          theme === "dark" && "dark",
          formatClasses[format],
        )}
        style={{ ...palettes[theme], borderRadius: u(28), padding: "var(--pad)" } as React.CSSProperties}
      >
        <Backdrop />

        <header className="flex items-center justify-between" style={{ gap: u(12) }}>
          <span className="flex items-center" style={{ gap: u(12) }}>
            <AppIcon className="-my-[calc(var(--u)*6)] -ml-[calc(var(--u)*6)] size-[calc(var(--u)*52)]" />
            <span className="font-medium tracking-[-0.02em] text-[var(--fc-strong)]" style={{ fontSize: u(square ? 24 : 22) }}>
              Eyezen
            </span>
          </span>
          <span className="text-[var(--fc-faint)]" style={{ fontSize: u(square ? 19 : 18) }}>
            {date}
          </span>
        </header>

        <div className="flex flex-1 flex-col justify-center" style={{ paddingBlock: u(20) }}>
          {square && (
            <div>
              <p className="text-[var(--fc-muted)]" style={{ fontSize: u(22) }}>
                At my Mac
              </p>
              <p
                className="tabular leading-[1] font-medium tracking-[-0.05em] text-[var(--fc-strong)]"
                style={{ fontSize: `var(--big, ${u(120)})`, marginTop: u(8) }}
              >
                {formatMinutes(Math.round(print.active))}
              </p>
            </div>
          )}
          <Stats print={print} showsActive={!square} square={square} />
          <PrintGrid print={print} square={square} />
        </div>

        <footer className="flex flex-wrap items-center justify-between" style={{ gap: `${u(10)} ${u(16)}` }}>
          <Legend square={square} />
          <p className="text-[var(--fc-faint)]" style={{ fontSize: u(square ? 16 : 15) }}>
            {number ? `Day ${number} of my collection · ` : ""}Eyezen for Mac
          </p>
        </footer>
      </article>
    </div>
  );
}

/**
 * The print as the Today page shows it: in the page's own colours, with its
 * numbers above and its legend below. Labels move above their rows on phones.
 */
export function DayPrintPanel({ print }: { print: DayPrint }) {
  return (
    <div className="@container/print">
      <div
        className={cn(
          "[--label:180px] [--u:0.74px]",
          "[--fc-accent:#14b8a6] [--fc-faint:var(--muted-foreground)] [--fc-muted:var(--muted-foreground)] [--fc-strong:var(--foreground)] [--fc-track:var(--ribbon-track)]",
          "@max-xl/print:[--cell-gap:2px] @max-xl/print:[--cols:repeat(24,minmax(0,1fr))] @max-xl/print:[--label-col:1/-1] @max-xl/print:[--label-pad:0px]",
          "@max-xl/print:[--label-top:6px] @max-xl/print:[--spacer:none] @max-xl/print:[--stat-cols:repeat(2,minmax(0,1fr))]",
        )}
      >
        <Stats print={print} showsActive square={false} compact />
        <PrintGrid print={print} />
        <div className="mt-3.5">
          <Legend square={false} />
        </div>
      </div>
    </div>
  );
}

function Stats({ print, showsActive, square, compact = false }: { print: DayPrint; showsActive: boolean; square: boolean; compact?: boolean }) {
  const stats = [
    ...(showsActive ? [{ value: formatMinutes(Math.round(print.active)), label: "Active" }] : []),
    { value: formatMinutes(Math.round(print.longestFocus)), label: "Longest focus" },
    { value: String(print.breakCount), label: print.breakCount === 1 ? "Break" : "Breaks" },
    { value: `${print.ringsClosed} of 3`, label: "Rings closed" },
  ];
  return (
    <dl
      className="grid justify-start"
      style={{
        gridTemplateColumns: "var(--stat-cols, repeat(4, max-content))",
        columnGap: u(square ? 44 : 56),
        rowGap: u(14),
        marginTop: u(square ? 22 : 0),
        marginBottom: u(square ? 52 : compact ? 22 : 34),
      }}
    >
      {stats.map((s) => (
        <div key={s.label} className="flex flex-col-reverse">
          <dt className="text-[var(--fc-muted)]" style={{ fontSize: u(square ? 17 : 16), marginTop: u(2) }}>
            {s.label}
          </dt>
          <dd className="tabular font-medium tracking-[-0.03em] text-[var(--fc-strong)]" style={{ fontSize: u(square ? 30 : compact ? 25 : 34) }}>
            {s.value}
          </dd>
        </div>
      ))}
    </dl>
  );
}

/** The grid itself: the whole day, the top apps, then breaks. */
export function PrintGrid({ print, square = false }: { print: DayPrint; square?: boolean }) {
  const fontSize = u(square ? 18 : 17);
  return (
    <div
      role="img"
      aria-label={`${formatMinutes(Math.round(print.active))} active, mostly ${
        print.topCategory ? categories[print.topCategory].label.toLowerCase() : "idle"
      }, with ${print.apps.map((a) => a.app).join(", ")} at the top, and ${print.breakCount} breaks`}
      className="grid items-center"
      style={{
        gridTemplateColumns: `var(--cols, var(--label) repeat(${PRINT_HOURS}, minmax(0, 1fr)))`,
        gap: `var(--cell-gap, ${u(4)})`,
      }}
    >
      {/* The corner above the labels; gone when the labels sit above their rows. */}
      <span aria-hidden style={{ display: "var(--spacer, block)" }} />
      {columns.map((c) => (
        <span key={c} aria-hidden className="overflow-visible whitespace-nowrap text-[var(--fc-faint)]" style={{ fontSize: u(14) }}>
          {printAxisLabel(c)}
        </span>
      ))}

      <RowLabel name="Whole day" total={print.active} fontSize={fontSize} strong>
        <Icon icon={Sun03Icon} size={0} className="text-[var(--fc-muted)] [height:calc(var(--u)*20)] [width:calc(var(--u)*20)]" />
      </RowLabel>
      {columns.map((c) => (
        <Cell
          key={c}
          minutes={print.minutes[c]}
          color={printCategoryColor(print.categories[c])}
          title={`${printHourName(c)}: ${formatMinutes(Math.round(print.minutes[c]))}${
            print.categories[c] ? `, mostly ${categories[print.categories[c]!].label.toLowerCase()}` : ""
          }`}
        />
      ))}

      {print.apps.map((app) => (
        <AppRow key={app.app} app={app} fontSize={fontSize} />
      ))}

      <RowLabel name="Breaks" total={null} count={print.breakCount} fontSize={fontSize}>
        <span className="block rounded-full bg-[var(--fc-accent)]" style={{ width: u(10), height: u(10) }} />
      </RowLabel>
      {columns.map((c) => {
        const n = print.breaks[c];
        const scale = n === 0 ? 0 : n === 1 ? 0.42 : n === 2 ? 0.58 : 0.74;
        return (
          <span key={c} aria-hidden className="grid aspect-square place-items-center" title={n ? `${printHourName(c)}: ${n === 1 ? "1 break" : `${n} breaks`}` : undefined}>
            {n > 0 && <span className="rounded-full bg-[var(--fc-accent)]" style={{ width: `${scale * 100}%`, height: `${scale * 100}%` }} />}
          </span>
        );
      })}
    </div>
  );
}

function AppRow({ app, fontSize }: { app: DayPrint["apps"][number]; fontSize: string }) {
  const color = categories[app.category].color;
  const glyph = glyphs[app.app];
  return (
    <>
      <RowLabel name={app.app} total={app.total} fontSize={fontSize}>
        {glyph ? (
          <AppGlyph app={glyph} size={u(22)} className="rounded-[22%]" />
        ) : (
          <span className="block rounded-full" style={{ width: u(10), height: u(10), backgroundColor: color }} />
        )}
      </RowLabel>
      {columns.map((c) => (
        <Cell key={c} minutes={app.minutes[c]} color={color} title={`${app.app}, ${printHourName(c)}: ${formatMinutes(Math.round(app.minutes[c]))}`} />
      ))}
    </>
  );
}

function RowLabel({
  name,
  total,
  count,
  fontSize,
  strong,
  children,
}: {
  name: string;
  total: number | null;
  count?: number;
  fontSize: string;
  strong?: boolean;
  children: React.ReactNode;
}) {
  return (
    <span
      className="flex min-w-0 items-center"
      style={{
        gridColumn: "var(--label-col, auto)",
        gap: u(8),
        paddingTop: "var(--label-top, 0px)",
        paddingRight: `var(--label-pad, ${u(8)})`,
        fontSize,
      }}
    >
      <span className="grid shrink-0 place-items-center" style={{ width: u(22), height: u(22) }}>
        {children}
      </span>
      <span className={cn("truncate text-[var(--fc-strong)]", strong && "font-medium")}>{name}</span>
      <span className="tabular ml-auto shrink-0 text-[var(--fc-muted)]" style={{ fontSize: `calc(${fontSize} * 0.9)` }}>
        {total !== null ? formatMinutes(Math.round(total)) : count}
      </span>
    </span>
  );
}

function Cell({ minutes, color, title }: { minutes: number; color: string; title: string }) {
  const level = printLevel(minutes);
  return (
    <span
      aria-hidden
      title={level ? title : undefined}
      className="block aspect-square bg-[var(--fc-track)]"
      style={{
        borderRadius: "24%",
        backgroundImage: level ? `linear-gradient(${withAlpha(color, printStrength[level])}, ${withAlpha(color, printStrength[level])})` : undefined,
      }}
    />
  );
}

function Legend({ square }: { square: boolean }) {
  const size = u(square ? 14 : 13);
  return (
    <p className="flex items-center text-[var(--fc-faint)]" style={{ gap: u(5), fontSize: u(square ? 15 : 14) }} aria-hidden>
      <span>Fewer minutes</span>
      {printStrength.map((s, i) => (
        <span
          key={i}
          className="block bg-[var(--fc-track)]"
          style={{
            width: size,
            height: size,
            borderRadius: "24%",
            backgroundImage: i ? `linear-gradient(${withAlpha("#22C55E", s)}, ${withAlpha("#22C55E", s)})` : undefined,
          }}
        />
      ))}
      <span>More</span>
      <span className="block rounded-full bg-[var(--fc-accent)]" style={{ width: u(8), height: u(8), marginLeft: u(12) }} />
      <span>Break</span>
    </p>
  );
}
