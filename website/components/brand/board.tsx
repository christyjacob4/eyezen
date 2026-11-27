import {
  AppleIcon,
  BatteryFullIcon,
  PauseIcon,
  ToggleOnIcon,
  ViewIcon,
  Wifi01Icon,
} from "@hugeicons/core-free-icons";
import { AppIconArt, Mark } from "@/components/brand/art";
import { AppGlyph } from "@/components/replicas/app-glyph";
import { Icon } from "@/components/ui/icon";
import { type Direction, type LogoId, fontById, fontStack, paletteById } from "@/lib/brand/directions";
import { logoById } from "@/lib/brand/logos";
import { cn } from "@/lib/utils";

/** Scopes a section to one direction's palette and type (see brandCss). */
export function scopeAttrs(d: Direction) {
  return {
    "data-brand-palette": d.palette,
    "data-brand-display": d.display,
    "data-brand-body": d.body,
    "data-brand-mono": d.mono,
  };
}

function Panel({ title, note, className, children }: { title: string; note?: string; className?: string; children: React.ReactNode }) {
  return (
    <section className={cn("rounded-[20px] border border-border bg-surface p-5 sm:p-6", className)}>
      <h3 className="text-[13px] font-medium text-muted-foreground">{title}</h3>
      {note ? <p className="mt-1 max-w-[56ch] text-[12.5px] leading-relaxed text-faint-foreground">{note}</p> : null}
      <div className="mt-4">{children}</div>
    </section>
  );
}

export function Wordmark({ d, size = 22, className }: { d: Direction; size?: number | string; className?: string }) {
  const display = fontById(d.display);
  return (
    <span
      className={cn("leading-none", className)}
      style={{
        fontFamily: fontStack(display),
        fontWeight: d.wordmark.weight,
        letterSpacing: d.wordmark.tracking,
        fontVariationSettings: display.variation,
        fontSize: size,
      }}
    >
      {d.wordmark.text}
    </span>
  );
}

function IconPanel({ d }: { d: Direction }) {
  return (
    <Panel title="App icon" note="Drawn on Apple's 1024 grid. The dark version is what macOS 26 shows when icons follow dark mode.">
      <div className="grid grid-cols-2 gap-2.5">
        <div
          className="grid aspect-[4/3] place-items-center rounded-[16px]"
          style={{ background: "radial-gradient(120% 90% at 30% 10%, var(--wall-1), var(--wall-2) 70%, var(--wall-3))" }}
        >
          <AppIconArt id={d.icon} size={168} title={`${d.name} app icon`} />
        </div>
        <div className="grid aspect-[4/3] place-items-center rounded-[16px] bg-[radial-gradient(120%_90%_at_30%_10%,#26282d,#101113_70%)]">
          {d.icon === "current" ? (
            <p className="px-4 text-center text-[12.5px] text-white/55">No dark version today</p>
          ) : (
            <AppIconArt id={d.icon} size={168} appearance="dark" title={`${d.name} app icon, dark`} />
          )}
        </div>
      </div>
      <div className="mt-5 flex flex-wrap items-end gap-5">
        {[128, 64, 32, 16].map((s) => (
          <figure key={s} className="grid justify-items-center gap-1.5">
            <AppIconArt id={d.icon} size={s} />
            <figcaption className="font-mono text-[11px] text-faint-foreground">{s}</figcaption>
          </figure>
        ))}
      </div>
    </Panel>
  );
}

function MarkPanel({ d }: { d: Direction }) {
  const p = paletteById(d.palette);
  const mark: LogoId = d.icon === "current" ? "ring" : d.icon;
  const tiles = [
    { label: "On paper", bg: p.light.background, color: p.light.foreground, accent: p.light.primary },
    { label: "On ink", bg: p.light.foreground, color: p.dark.foreground, accent: p.dark.primary },
    { label: "On accent", bg: p.light.primaryInk, color: "#fff", accent: undefined },
  ];
  return (
    <Panel title="Mark" note={logoById(d.icon).construction}>
      <div className="grid grid-cols-3 gap-2.5">
        {tiles.map((t) => (
          <figure key={t.label} className="grid gap-2">
            <div className="grid aspect-square place-items-center rounded-[14px] ring-1 ring-black/5" style={{ background: t.bg }}>
              <Mark id={mark} size={72} color={t.color} accent={t.accent} />
            </div>
            <figcaption className="text-[12px] text-muted-foreground">{t.label}</figcaption>
          </figure>
        ))}
      </div>
      <div className="mt-4 flex items-center gap-4 text-foreground">
        {[48, 32, 24, 16].map((s) => (
          <Mark key={s} id={mark} size={s} />
        ))}
        <span className="text-[12px] text-muted-foreground">One colour at 48, 32, 24 and 16</span>
      </div>
    </Panel>
  );
}

function LockupPanel({ d }: { d: Direction }) {
  const p = paletteById(d.palette);
  const mark: LogoId = d.icon === "current" ? "ring" : d.icon;
  return (
    <Panel title="Lockups">
      <div className="grid gap-2.5">
        <div className="flex items-center gap-3 rounded-[14px] px-6 py-7 ring-1 ring-black/5" style={{ background: p.light.background, color: p.light.foreground }}>
          <Mark id={mark} size={40} color={p.light.foreground} accent={p.light.primary} />
          <Wordmark d={d} size={34} />
        </div>
        <div className="flex items-center gap-3 rounded-[14px] px-6 py-7" style={{ background: p.dark.background, color: p.dark.foreground }}>
          <AppIconArt id={d.icon} size={44} />
          <Wordmark d={d} size={34} />
        </div>
        <div className="grid justify-items-center gap-3 rounded-[14px] px-6 py-7 ring-1 ring-black/5" style={{ background: p.light.surface3, color: p.light.foreground }}>
          <AppIconArt id={d.icon} size={64} />
          <Wordmark d={d} size={26} />
        </div>
      </div>
    </Panel>
  );
}

function ColourPanel({ d }: { d: Direction }) {
  const p = paletteById(d.palette);
  const schemes = [
    { label: "Light", s: p.light },
    { label: "Dark", s: p.dark },
  ];
  return (
    <Panel title="Colour" note="Named colours, then the light and dark themes the site and app are built from.">
      <ul className="grid gap-2">
        {p.swatches.map((sw) => (
          <li key={sw.name} className="flex items-center gap-3">
            <span className="size-10 shrink-0 rounded-[10px] ring-1 ring-black/10" style={{ background: sw.hex }} />
            <span className="min-w-0 flex-1">
              <span className="block text-[13.5px] text-foreground">{sw.name}</span>
              <span className="block text-[12px] text-muted-foreground">{sw.role}</span>
            </span>
            <span className="font-mono text-[12px] text-muted-foreground">{sw.hex}</span>
          </li>
        ))}
      </ul>
      <div className="mt-5 grid gap-2">
        {schemes.map(({ label, s }) => (
          <div key={label} className="flex items-center gap-3 rounded-[12px] p-2 pr-3 ring-1 ring-black/5" style={{ background: s.background }}>
            <span className="flex overflow-hidden rounded-[8px] ring-1 ring-black/10">
              {[s.background, s.surface, s.surface3, s.border, s.muted, s.foreground, s.primary, s.primaryInk].map((c, i) => (
                <span key={i} className="h-7 w-5 sm:w-6" style={{ background: c }} />
              ))}
            </span>
            <span className="text-[12.5px]" style={{ color: s.foreground }}>
              {label}
            </span>
            <span className="ml-auto rounded-[7px] px-2.5 py-1 text-[12px] font-medium" style={{ background: s.primaryInk, color: s.primaryForeground }}>
              Button
            </span>
          </div>
        ))}
      </div>
    </Panel>
  );
}

function TypePanel({ d }: { d: Direction }) {
  const display = fontById(d.display);
  const body = fontById(d.body);
  const mono = fontById(d.mono);
  return (
    <Panel title="Type">
      <p className="brand-display text-[clamp(34px,4.4vw,52px)] leading-[1.02] text-foreground">Look up. Your eyes will thank you.</p>
      <p className="mt-4 max-w-[52ch] text-[15.5px] leading-relaxed text-muted-foreground">
        Every twenty minutes, look at something twenty feet away for twenty seconds. Eyezen keeps the rhythm and steps aside
        when you&apos;re on a call.
      </p>
      <p className="mt-4 flex flex-wrap items-baseline gap-x-5 gap-y-1 text-primary-ink">
        <span className="font-mono text-[36px] leading-none tracking-[-0.03em] tabular-nums">12:34</span>
        <span className="font-mono text-[18px] tracking-[0.02em] text-muted-foreground">0O 1lI 5S 8B</span>
      </p>
      <dl className="mt-5 grid gap-3 border-t border-border pt-4 sm:grid-cols-3">
        {[
          { role: "Headlines", f: display },
          { role: "Text", f: body },
          { role: "Numbers", f: mono },
        ].map(({ role, f }) => (
          <div key={role}>
            <dt className="text-[12px] text-muted-foreground">{role}</dt>
            <dd className="mt-0.5 text-[13.5px] text-foreground">{f.name}</dd>
            <dd className="mt-1 text-[12px] leading-relaxed text-faint-foreground">{f.note}</dd>
          </div>
        ))}
      </dl>
    </Panel>
  );
}

const ribbon = [
  [8, 4], [13, 9], [23, 3], [27, 13], [42, 6], [50, 4], [56, 10], [69, 5], [76, 8], [87, 4],
] as const;
const breaks = [12.5, 22, 26, 34, 41, 48.5, 55, 67, 74.5, 85];

/** The 1200 by 630 share card, set in the direction. Scales with its width. */
export function BrandCard({ d }: { d: Direction }) {
  const p = paletteById(d.palette).dark;
  return (
    <div
      className="relative aspect-[1200/630] w-full overflow-hidden rounded-[14px] [container-type:inline-size]"
      style={{ background: `radial-gradient(90% 120% at 85% -10%, color-mix(in oklab, ${p.primary} 30%, ${p.background}), ${p.background} 60%)`, color: p.foreground }}
    >
      <div className="absolute inset-0 flex flex-col p-[5cqw]">
        <div className="flex items-center justify-between">
          <span className="flex items-center gap-[1.4cqw]">
            <AppIconArt id={d.icon} size={64} style={{ width: "5.4cqw", height: "5.4cqw" }} />
            <Wordmark d={d} size="3cqw" />
          </span>
          <span style={{ fontSize: "1.9cqw", color: p.muted }}>Thursday, 26 November</span>
        </div>
        <div className="mt-auto flex items-baseline gap-[2cqw]">
          <span className="brand-display leading-[0.9]" style={{ fontSize: "11cqw" }}>
            5h 12m
          </span>
          <span style={{ fontSize: "2.3cqw", color: p.muted }}>focused today</span>
        </div>
        <div className="mt-[2.4cqw] flex gap-[3.2cqw]" style={{ fontSize: "2cqw" }}>
          <span>
            <b style={{ color: p.primary, fontWeight: 600 }}>14</b> breaks
          </span>
          <span>
            <b style={{ color: p.primary, fontWeight: 600 }}>93%</b> eyes rested
          </span>
          <span>
            <b style={{ color: p.primary, fontWeight: 600 }}>6 days</b> in a row
          </span>
        </div>
        <div className="relative mt-[3cqw] h-[3.2cqw] rounded-[0.8cqw]" style={{ background: "rgb(255 255 255 / 0.06)" }}>
          {ribbon.map(([x, w], i) => (
            <span
              key={i}
              className="absolute top-0 bottom-0 rounded-[0.5cqw]"
              style={{ left: `${x}%`, width: `${w}%`, background: i % 3 === 1 ? p.support : p.primary, opacity: i % 3 === 2 ? 0.55 : 1 }}
            />
          ))}
          {breaks.map((x) => (
            <span key={x} className="absolute -top-[1.4cqw] h-[0.9cqw] w-[0.35cqw] rounded-full" style={{ left: `${x}%`, background: p.foreground, opacity: 0.7 }} />
          ))}
        </div>
        <div className="mt-[3cqw] flex items-center justify-between" style={{ fontSize: "1.8cqw", color: p.muted }}>
          <span>Peak focus 10 to 11 AM</span>
          <span>eyezen.dev</span>
        </div>
      </div>
    </div>
  );
}

function MenuBarStrip({ d, dark }: { d: Direction; dark: boolean }) {
  const mark: LogoId = d.icon;
  return (
    <div
      className="flex h-8 items-center justify-between rounded-[10px] px-3 text-[12.5px]"
      style={{ background: dark ? "#1d1d1f" : "#ececee", color: dark ? "#f5f5f7" : "#1d1d1f" }}
      aria-hidden
    >
      <span className="flex items-center gap-3.5">
        <Icon icon={AppleIcon} size={13} strokeWidth={2} />
        <b className="font-semibold">Xcode</b>
        <span className="hidden opacity-80 sm:inline">File</span>
        <span className="hidden opacity-80 sm:inline">Edit</span>
      </span>
      <span className="flex items-center gap-3">
        <span className="flex items-center gap-1.5">
          {mark === "current" ? <Icon icon={ViewIcon} size={14} strokeWidth={1.9} /> : <Mark id={mark} size={16} />}
          <span className="font-mono text-[12px] tabular-nums">12:34</span>
        </span>
        <Icon icon={Wifi01Icon} size={14} />
        <Icon icon={BatteryFullIcon} size={16} />
        <Icon icon={ToggleOnIcon} size={15} className="hidden sm:block" />
        <span className="tabular-nums">Thu 9:41</span>
      </span>
    </div>
  );
}

function IslandRing({ r, width, color }: { r: number; width: number; color: string }) {
  const c = 2 * Math.PI * r;
  const box = r * 2 + width + 2;
  return (
    <svg width={box} height={box} viewBox={`0 0 ${box} ${box}`} aria-hidden>
      <circle cx={box / 2} cy={box / 2} r={r} fill="none" stroke="#fff" strokeOpacity="0.16" strokeWidth={width} />
      <circle
        cx={box / 2}
        cy={box / 2}
        r={r}
        fill="none"
        stroke={color}
        strokeWidth={width}
        strokeLinecap="round"
        strokeDasharray={`${c * 0.62} ${c}`}
        transform={`rotate(-90 ${box / 2} ${box / 2})`}
      />
    </svg>
  );
}

/** The top of a MacBook screen: wallpaper, menu bar and the notch, with the island. */
function NotchScreen({ d, expanded }: { d: Direction; expanded: boolean }) {
  const p = paletteById(d.palette).dark;
  const mark: LogoId = d.icon === "current" ? "ring" : d.icon;
  return (
    <figure className="grid gap-2">
      <div
        className={cn("relative overflow-hidden rounded-[14px]", expanded ? "h-[170px]" : "h-[64px]")}
        style={{ background: "linear-gradient(160deg, var(--wall-1), var(--wall-2) 55%, var(--wall-3))" }}
        aria-hidden
      >
        <div className="flex h-[26px] items-center justify-between bg-white/50 px-3 text-[11px] text-black/80 backdrop-blur-xl">
          <span className="flex items-center gap-3">
            <Icon icon={AppleIcon} size={11} strokeWidth={2} />
            <b className="font-semibold">Xcode</b>
            <span className="opacity-75">File</span>
          </span>
          <span className="flex items-center gap-2.5">
            <Icon icon={Wifi01Icon} size={12} />
            <Icon icon={BatteryFullIcon} size={13} />
            <span className="tabular-nums">9:41</span>
          </span>
        </div>
        {expanded ? (
          <div className="absolute top-0 left-1/2 w-[min(300px,88%)] -translate-x-1/2 rounded-b-[26px] bg-black px-4 pt-3 pb-4 text-white shadow-[0_22px_50px_-18px_rgb(0_0_0/0.7)]">
            <div className="flex items-center gap-3">
              <span className="relative grid place-items-center">
                <IslandRing r={21} width={4.5} color={p.primary} />
                <span className="absolute" style={{ color: p.primary }}>
                  <Mark id={mark} size={16} />
                </span>
              </span>
              <span className="min-w-0">
                <span className="block font-mono text-[21px] leading-none tracking-[-0.03em] tabular-nums">12:34</span>
                <span className="mt-1 block text-[11px] text-white/55">until your next break</span>
              </span>
            </div>
            <div className="mt-3 grid grid-cols-3 gap-1.5 text-[11px]">
              <span className="flex items-center justify-center gap-1 rounded-[10px] bg-white/10 py-1.5">
                <Icon icon={PauseIcon} size={11} /> Pause
              </span>
              <span className="rounded-[10px] py-1.5 text-center font-medium" style={{ background: p.primary, color: p.primaryForeground }}>
                Break now
              </span>
              <span className="rounded-[10px] bg-white/10 py-1.5 text-center">+5 min</span>
            </div>
          </div>
        ) : (
          <div className="absolute top-0 left-1/2 flex h-[26px] w-[196px] -translate-x-1/2 items-center justify-between rounded-b-[10px] bg-black px-2.5 text-white">
            <IslandRing r={6} width={2.2} color={p.primary} />
            <span className="font-mono text-[10.5px] tabular-nums text-white/85">12:34</span>
          </div>
        )}
      </div>
      <figcaption className="text-[12px] text-muted-foreground">{expanded ? "On hover" : "At rest: the notch, with the time beside it"}</figcaption>
    </figure>
  );
}

function ProductPanel({ d }: { d: Direction }) {
  return (
    <Panel
      title="In the product"
      note="The menu bar item on light and dark bars, the notch island at rest and on hover, and the Dock."
      className="lg:col-span-2"
    >
      <div className="grid gap-4 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.15fr)]">
        <div className="grid content-start gap-3">
          <MenuBarStrip d={d} dark={false} />
          <MenuBarStrip d={d} dark />
          <div
            className="mt-1 flex items-end justify-center rounded-[18px] px-4 pt-6 pb-2"
            style={{ background: "linear-gradient(180deg, var(--wall-2), var(--wall-3))" }}
            aria-hidden
          >
            <div className="flex items-end gap-2 rounded-[20px] border border-white/40 bg-white/35 px-2.5 pt-2.5 pb-1.5 backdrop-blur-xl">
              {(["xcode", "chrome", "slack", "figma", "notion"] as const).map((app) => (
                <AppGlyph key={app} app={app} size={44} className="rounded-[11px]" />
              ))}
              <span className="grid justify-items-center gap-1">
                <AppIconArt id={d.icon} size={52} className="-mb-0.5" />
                <span className="size-1 rounded-full bg-black/60" />
              </span>
            </div>
          </div>
        </div>
        <div className="grid content-start gap-3">
          <NotchScreen d={d} expanded={false} />
          <NotchScreen d={d} expanded />
        </div>
      </div>
    </Panel>
  );
}

export function DirectionBoard({ d }: { d: Direction }) {
  return (
    <article id={d.id} {...scopeAttrs(d)} className="scroll-mt-6 bg-background font-sans text-foreground">
      <div className="mx-auto max-w-[1240px] px-4 py-16 sm:px-8 sm:py-24">
        <header className="grid gap-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.1fr)] lg:items-end">
          <div className="flex items-center gap-5">
            <AppIconArt id={d.icon} size={96} />
            <div>
              <h2 className="text-[clamp(40px,6vw,72px)] leading-[0.95] font-medium tracking-[-0.04em]">{d.name}</h2>
              <p className="mt-2 text-[16px] text-primary-ink">{d.idea}</p>
            </div>
          </div>
          <div>
            <p className="max-w-[62ch] text-[15.5px] leading-relaxed text-muted-foreground">{d.concept}</p>
            <div className="mt-4 flex flex-wrap items-center gap-2">
              {d.keywords.map((k) => (
                <span key={k} className="rounded-full border border-border px-3 py-1 text-[12.5px] text-foreground">
                  {k}
                </span>
              ))}
              <a
                href={`/?brand=${d.id}`}
                className="ml-auto rounded-[10px] bg-primary-ink px-3.5 py-2 text-[13px] font-medium text-primary-foreground focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 focus-visible:outline-none"
              >
                Try it on the site
              </a>
            </div>
          </div>
        </header>

        <div className="mt-10 grid gap-4 lg:grid-cols-2">
          <IconPanel d={d} />
          <MarkPanel d={d} />
          <LockupPanel d={d} />
          <ColourPanel d={d} />
          <TypePanel d={d} />
          <Panel title="Brand card, 1200 by 630" note="What a shared Focus Card or link preview looks like in this direction.">
            <BrandCard d={d} />
          </Panel>
          <ProductPanel d={d} />
        </div>
      </div>
    </article>
  );
}
