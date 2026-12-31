import { type CSSProperties, type ReactNode, useId } from "react";
import type { LogoId } from "@/lib/brand/logos";
import { Mark as TodayMark } from "@/components/home/mark";
import appIconPng from "@/public/app-icon.png";

/*
 * Artwork for the logo candidates. Each logo has one set of shapes on a 64-unit
 * grid: the flat mark draws it at text size, and the app icon draws the same
 * shapes on Apple's 1024 grid over its own background. Icon colours come from
 * the palette's --brand-* variables (see brandCss), so every logo works with
 * every palette. Ids come from useId, so gradients never leak between icons
 * drawn in different palettes on the same page.
 */

export type Appearance = "default" | "dark";

/** The macOS icon body: a superellipse, 824 units wide on the 1024 canvas. */
function squirclePath(x = 100, y = 100, size = 824, n = 5, steps = 180): string {
  const a = size / 2;
  const cx = x + a;
  const cy = y + a;
  let d = "";
  for (let i = 0; i < steps; i++) {
    const t = (i / steps) * 2 * Math.PI;
    const c = Math.cos(t);
    const s = Math.sin(t);
    const px = cx + a * Math.sign(c) * Math.abs(c) ** (2 / n);
    const py = cy + a * Math.sign(s) * Math.abs(s) ** (2 / n);
    d += `${i ? "L" : "M"}${px.toFixed(1)} ${py.toFixed(1)}`;
  }
  return `${d}Z`;
}

const BODY = squirclePath();

// Palette colours that stay put in dark mode, so icons look the same on a light or dark page.
const A = "var(--brand-accent)";
const DEEP = "var(--brand-accent-deep)";
const BRIGHT = "var(--brand-accent-bright)";
const SUPPORT = "var(--brand-support)";
const PAPER = "var(--brand-paper)";
const INK = "var(--brand-ink)";
const NIGHT = "var(--brand-night)";
const SUN = "#ffc247";
const mix = (a: string, pct: number, b: string) => `color-mix(in oklab, ${a} ${pct}%, ${b})`;

// Colours go in style rather than attributes, so CSS variables resolve everywhere.
const stroke = (c: string): CSSProperties => ({ stroke: c });
const fill = (c: string): CSSProperties => ({ fill: c });

/** Points along a quadratic curve, with the unit normal on the convex side. */
function quadPoint(p0: [number, number], p1: [number, number], p2: [number, number], t: number) {
  const x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0];
  const y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1];
  const dx = 2 * (1 - t) * (p1[0] - p0[0]) + 2 * t * (p2[0] - p1[0]);
  const dy = 2 * (1 - t) * (p1[1] - p0[1]) + 2 * t * (p2[1] - p1[1]);
  const len = Math.hypot(dx, dy);
  // Rotate the tangent a quarter turn clockwise: for a curve bowing down,
  // this points down and outward, which is where lashes grow.
  return { x, y, nx: -dy / len, ny: dx / len };
}

function lashes(p0: [number, number], p1: [number, number], p2: [number, number], from: number, to: number) {
  return [0.22, 0.5, 0.78]
    .map((t) => {
      const p = quadPoint(p0, p1, p2, t);
      return `M${(p.x + p.nx * from).toFixed(2)} ${(p.y + p.ny * from).toFixed(2)}L${(p.x + p.nx * to).toFixed(2)} ${(p.y + p.ny * to).toFixed(2)}`;
    })
    .join("");
}

/** A brush circle: blunt where it starts, full in the middle, tapering to a point. */
function ensoPath(cx: number, cy: number, r: number, width: number, start = -58, sweep = 322, steps = 120) {
  const outer: string[] = [];
  const inner: string[] = [];
  let cap = { x: 0, y: 0, r: 0 };
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const theta = ((start + sweep * t) * Math.PI) / 180;
    const w = width * (0.55 + 0.45 * Math.sin(Math.PI * t) ** 0.6) * (1 - 0.94 * t ** 3.2);
    const rr = r * (1 + 0.016 * Math.sin(3 * Math.PI * t + 0.6));
    const c = Math.cos(theta);
    const s = Math.sin(theta);
    outer.push(`${(cx + (rr + w / 2) * c).toFixed(2)} ${(cy + (rr + w / 2) * s).toFixed(2)}`);
    inner.push(`${(cx + (rr - w / 2) * c).toFixed(2)} ${(cy + (rr - w / 2) * s).toFixed(2)}`);
    // Rounded, so the server and the browser print the same numbers.
    if (i === 0) cap = { x: +(cx + rr * c).toFixed(2), y: +(cy + rr * s).toFixed(2), r: +(w / 2).toFixed(2) };
  }
  return { d: `M${outer.join("L")}L${inner.reverse().join("L")}Z`, cap };
}

/** Sight lines from the edge of a circle towards a far point, stopping short of it. */
function sightLines(c: [number, number], r: number, f: [number, number], reach: number) {
  const dx = f[0] - c[0];
  const dy = f[1] - c[1];
  const d = Math.hypot(dx, dy);
  const base = Math.atan2(dy, dx);
  const phi = Math.acos(r / d);
  return [base - phi, base + phi]
    .map((a) => {
      const tx = c[0] + r * Math.cos(a);
      const ty = c[1] + r * Math.sin(a);
      const ex = tx + reach * (f[0] - tx);
      const ey = ty + reach * (f[1] - ty);
      return `M${tx.toFixed(2)} ${ty.toFixed(2)}L${ex.toFixed(2)} ${ey.toFixed(2)}`;
    })
    .join("");
}

const ALMOND = "M8 32 Q32 8 56 32 Q32 56 8 32 Z";
const LEAF = "M20.5 43.5 Q20.5 15.5 48.5 15.5 Q48.5 43.5 20.5 43.5 Z";
const ENSO = ensoPath(32, 32.5, 19.5, 11.5);
const FOCAL = { c: [21, 32] as [number, number], r: 11, f: [55, 32] as [number, number] };
const BLINK: [number, number][] = [
  [11, 22],
  [32, 46],
  [53, 22],
];
// The notch with a round hole for the pupil (drawn with evenodd).
const NOTCH = "M17 18 H47 V32 A12 12 0 0 1 35 44 H29 A12 12 0 0 1 17 32 Z M25.5 30 a6.5 6.5 0 1 0 13 0 a6.5 6.5 0 1 0 -13 0 Z";

type Ink = { color: string; accent: string; uid: string; track?: number };

/** A logo's shapes on the 64 grid, in a main colour and an accent. */
function geometry(id: LogoId, { color, accent, uid, track = 0.28 }: Ink): ReactNode {
  switch (id) {
    case "ring": {
      const c = 2 * Math.PI * 18;
      return (
        <>
          <circle cx="32" cy="32" r="18" fill="none" style={stroke(color)} strokeOpacity={track} strokeWidth="9" />
          <circle
            cx="32"
            cy="32"
            r="18"
            fill="none"
            style={stroke(color)}
            strokeWidth="9"
            strokeLinecap="round"
            strokeDasharray={`${c * 0.75} ${c}`}
            transform="rotate(-90 32 32)"
          />
          <circle cx="32" cy="32" r="7" style={fill(accent)} />
        </>
      );
    }
    case "lowercase":
      return (
        <>
          <path d="M17 32 H50" style={stroke(accent)} strokeWidth="6" />
          <path d="M50 32 A18 18 0 1 0 44.73 44.73" fill="none" style={stroke(color)} strokeWidth="7" strokeLinecap="round" />
        </>
      );
    case "enso":
      return (
        <>
          <path d={ENSO.d} style={fill(color)} />
          <circle cx={ENSO.cap.x} cy={ENSO.cap.y} r={ENSO.cap.r} style={fill(color)} />
          <circle cx="32" cy="32.5" r="5.5" style={fill(accent)} />
        </>
      );
    case "island":
      return (
        <>
          <path d="M6 20 H58" style={stroke(color)} strokeWidth="4" strokeLinecap="round" />
          <path d={NOTCH} fillRule="evenodd" style={fill(color)} />
          <circle cx="32" cy="30" r="3.6" style={fill(accent)} />
        </>
      );
    case "focal":
      return (
        <>
          <path
            d={sightLines(FOCAL.c, FOCAL.r, FOCAL.f, 0.8)}
            style={stroke(color)}
            strokeOpacity="0.55"
            strokeWidth="3.2"
            strokeLinecap="round"
          />
          <circle cx={FOCAL.c[0]} cy={FOCAL.c[1]} r={FOCAL.r} fill="none" style={stroke(color)} strokeWidth="5" />
          <circle cx={FOCAL.c[0]} cy={FOCAL.c[1]} r="4" style={fill(color)} />
          <circle cx={FOCAL.f[0]} cy={FOCAL.f[1]} r="3.8" style={fill(accent)} />
        </>
      );
    case "pause":
      return (
        <>
          <path d={ALMOND} fill="none" style={stroke(color)} strokeWidth="4.5" strokeLinejoin="round" />
          <path d="M28 26.5 V37.5 M36 26.5 V37.5" style={stroke(accent)} strokeWidth="4.5" strokeLinecap="round" />
        </>
      );
    case "glance":
      return (
        <>
          <defs>
            <clipPath id={`${uid}-eye`}>
              <path d={ALMOND} />
            </clipPath>
          </defs>
          <circle cx="38.5" cy="26.5" r="8.5" clipPath={`url(#${uid}-eye)`} style={fill(accent)} />
          <path d={ALMOND} fill="none" style={stroke(color)} strokeWidth="4.5" strokeLinejoin="round" />
        </>
      );
    case "far":
      return (
        <>
          <path d="M22 40 A10 10 0 0 1 42 40 Z" style={fill(accent)} />
          <path d="M11 40 Q32 6 53 40" fill="none" style={stroke(color)} strokeWidth="5" strokeLinecap="round" />
          <path d="M7 40 H57" style={stroke(color)} strokeWidth="5" strokeLinecap="round" />
        </>
      );
    case "blink": {
      const [p0, p1, p2] = BLINK;
      return (
        <>
          <path d={`M${p0} Q${p1} ${p2}`} fill="none" style={stroke(color)} strokeWidth="5" strokeLinecap="round" />
          <path d={lashes(p0, p1, p2, 4.5, 11.5)} style={stroke(accent)} strokeWidth="4.5" strokeLinecap="round" />
        </>
      );
    }
    case "leaf":
      return (
        <>
          <path d={LEAF} fill="none" style={stroke(color)} strokeWidth="4.5" strokeLinejoin="round" />
          <path d="M20.5 43.5 L15.5 48.5" style={stroke(color)} strokeWidth="4.5" strokeLinecap="round" />
          <circle cx="34.5" cy="29.5" r="5.5" style={fill(accent)} />
        </>
      );
    case "twenty":
      return (
        <>
          <path
            d="M10 25.5 A8 8 0 0 1 26 25.5 C26 31.5 14 37.5 10 46.5 H27"
            fill="none"
            style={stroke(color)}
            strokeWidth="6"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
          <ellipse cx="45" cy="32" rx="9.5" ry="14.5" fill="none" style={stroke(color)} strokeWidth="6" />
          <circle cx="45" cy="32" r="4.5" style={fill(accent)} />
        </>
      );
  }
}

function useSvgId() {
  return `ez${useId().replace(/[^a-zA-Z0-9_-]/g, "")}`;
}

type MarkProps = {
  id: LogoId;
  size?: number;
  /** Main colour; currentColor by default so the mark follows the text. */
  color?: string;
  /** Second colour (the pupil, the sun, the bar). Defaults to `color`, for one-colour use. */
  accent?: string;
  className?: string;
  style?: CSSProperties;
  title?: string;
};

/** The flat logo mark on a 64-unit grid. One colour unless `accent` is given. */
export function Mark({ id, size = 24, color = "currentColor", accent, className, style, title }: MarkProps) {
  const uid = useSvgId();
  const a11y = title ? { role: "img" as const, "aria-label": title } : { "aria-hidden": true as const };
  if (id === "current") {
    // Today's logo has its own drawing, with fewer rows the smaller it's shown.
    return (
      <span className={className} style={{ display: "inline-block", width: size, height: size, color, ...style }} {...a11y}>
        <TodayMark rows={size >= 28 ? 7 : 5} className="size-full" />
      </span>
    );
  }
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} className={className} style={style} {...a11y}>
      {geometry(id, { color, accent: accent ?? color, uid })}
    </svg>
  );
}

// ---------------------------------------------------------------------------
// App icons

function Linear({ id, from, to, diagonal = false }: { id: string; from: string; to: string; diagonal?: boolean }) {
  return (
    <linearGradient id={id} x1={diagonal ? 0.1 : 0} y1="0" x2={diagonal ? 0.9 : 0} y2="1">
      <stop offset="0" style={{ stopColor: from }} />
      <stop offset="1" style={{ stopColor: to }} />
    </linearGradient>
  );
}

function Glow({ id, color, cx, cy, r, opacity }: { id: string; color: string; cx: number; cy: number; r: number; opacity: number }) {
  return (
    <radialGradient id={id} cx={cx} cy={cy} r={r}>
      <stop offset="0" style={{ stopColor: color }} stopOpacity={opacity} />
      <stop offset="1" style={{ stopColor: color }} stopOpacity="0" />
    </radialGradient>
  );
}

/** The 64-grid shapes placed on the 1024 canvas, `k` canvas units per grid unit. */
function Placed({ k, children }: { k: number; children: ReactNode }) {
  const o = 512 - 32 * k;
  return <g transform={`translate(${o} ${o}) scale(${k})`}>{children}</g>;
}

type Tile = { defs: ReactNode; body: ReactNode };

/** Each logo's icon: its background treatment and the mark on it. */
function tile(id: Exclude<LogoId, "current">, uid: string, dark: boolean): Tile {
  const bg = `${uid}-bg`;
  const nightBg = <Linear id={bg} from={mix(NIGHT, 76, DEEP)} to={NIGHT} />;
  const canvas = (fillId: string) => <rect width="1024" height="1024" fill={`url(#${fillId})`} />;
  const glyph = (k: number, ink: Omit<Ink, "uid">) => <Placed k={k}>{geometry(id, { uid, ...ink })}</Placed>;
  switch (id) {
    case "ring":
      return {
        defs: (
          <>
            {dark ? nightBg : <Linear id={bg} from={mix(A, 80, "white")} to={mix(A, 58, DEEP)} />}
            <Glow id={`${uid}-sheen`} color="#fff" cx={0.5} cy={0.05} r={0.7} opacity={dark ? 0.06 : 0.22} />
          </>
        ),
        body: (
          <>
            {canvas(`${uid}-sheen`)}
            {glyph(11.5, { color: dark ? BRIGHT : "#fff", accent: dark ? BRIGHT : "#fff", track: 0.24 })}
          </>
        ),
      };
    case "lowercase":
      return {
        defs: dark ? nightBg : <Linear id={bg} from={mix(INK, 84, A)} to={INK} />,
        body: glyph(11, { color: PAPER, accent: BRIGHT }),
      };
    case "enso":
      return {
        defs: dark ? nightBg : <Linear id={bg} from="#ffffff" to={mix(PAPER, 86, A)} />,
        body: glyph(11, { color: dark ? PAPER : INK, accent: dark ? BRIGHT : A }),
      };
    case "island": {
      const c = 2 * Math.PI * 86;
      return {
        defs: (
          <>
            {dark ? nightBg : <Linear id={bg} from={mix(A, 34, "white")} to={mix(A, 76, DEEP)} diagonal />}
            <Glow id={`${uid}-glow`} color={SUPPORT} cx={0.86} cy={0.92} r={0.62} opacity={dark ? 0.22 : 0.55} />
          </>
        ),
        body: (
          <>
            {canvas(`${uid}-glow`)}
            {/* The island, hanging from the top of the screen. */}
            <path
              d="M222 0 V296 A124 124 0 0 0 346 420 H678 A124 124 0 0 0 802 296 V0 Z"
              fill="#000"
              stroke="#fff"
              strokeOpacity={dark ? 0.14 : 0}
              strokeWidth="6"
            />
            <circle cx="512" cy="262" r="86" fill="none" stroke="#fff" strokeOpacity="0.18" strokeWidth="34" />
            <circle
              cx="512"
              cy="262"
              r="86"
              fill="none"
              style={stroke(BRIGHT)}
              strokeWidth="34"
              strokeLinecap="round"
              strokeDasharray={`${c * 0.7} ${c}`}
              transform="rotate(-90 512 262)"
            />
            <circle cx="512" cy="262" r="31" style={fill(BRIGHT)} />
          </>
        ),
      };
    }
    case "focal": {
      const k = 11;
      const fx = 512 + (FOCAL.f[0] - 32) * k;
      return {
        defs: (
          <>
            {dark ? nightBg : <Linear id={bg} from={mix(A, 82, "white")} to={mix(DEEP, 74, NIGHT)} diagonal />}
            <radialGradient id={`${uid}-far`} gradientUnits="userSpaceOnUse" cx={fx} cy="512" r="150">
              <stop offset="0" style={{ stopColor: SUPPORT }} stopOpacity={dark ? 0.5 : 0.75} />
              <stop offset="1" style={{ stopColor: SUPPORT }} stopOpacity="0" />
            </radialGradient>
          </>
        ),
        body: (
          <>
            <circle cx={fx} cy="512" r="150" fill={`url(#${uid}-far)`} />
            {glyph(k, { color: dark ? BRIGHT : "#fff", accent: dark ? mix(SUPPORT, 60, "white") : "#fff" })}
          </>
        ),
      };
    }
    case "pause":
      return {
        defs: dark ? (
          nightBg
        ) : (
          <radialGradient id={bg} cx="0.5" cy="0.32" r="0.78">
            <stop offset="0" style={{ stopColor: mix(A, 72, "white") }} />
            <stop offset="1" style={{ stopColor: mix(A, 60, DEEP) }} />
          </radialGradient>
        ),
        body: glyph(10.5, { color: dark ? BRIGHT : "#fff", accent: dark ? BRIGHT : "#fff" }),
      };
    case "glance":
      return {
        defs: dark ? nightBg : <Linear id={bg} from={mix(A, 9, "white")} to={mix(A, 24, "white")} />,
        body: (
          <Placed k={10.5}>
            {geometry("glance", { uid, color: dark ? PAPER : INK, accent: dark ? BRIGHT : A })}
            <circle cx="40" cy="26.5" r="2" fill="#fff" fillOpacity="0.9" />
          </Placed>
        ),
      };
    case "far": {
      const k = 11.5;
      const horizon = (512 + 8 * k) / 1024;
      const ink = dark ? BRIGHT : "#fff";
      return {
        defs: (
          <linearGradient id={bg} gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="1024">
            <stop offset="0.1" style={{ stopColor: dark ? NIGHT : mix(DEEP, 62, A) }} />
            <stop offset={horizon} style={{ stopColor: dark ? mix(DEEP, 55, NIGHT) : mix(A, 42, "white") }} />
            <stop offset={horizon + 0.001} style={{ stopColor: dark ? mix(NIGHT, 82, DEEP) : mix(A, 78, DEEP) }} />
            <stop offset="0.9" style={{ stopColor: dark ? NIGHT : DEEP }} />
          </linearGradient>
        ),
        body: (
          <Placed k={k}>
            {geometry("far", { uid, color: ink, accent: SUN })}
            {/* The sun's reflection, fading towards you. */}
            <path d="M20 47.5 H44" style={stroke(ink)} strokeOpacity="0.5" strokeWidth="3" strokeLinecap="round" />
            <path d="M27 54 H37" style={stroke(ink)} strokeOpacity="0.28" strokeWidth="3" strokeLinecap="round" />
          </Placed>
        ),
      };
    }
    case "blink":
      return {
        defs: (
          <>
            {dark ? nightBg : <Linear id={bg} from={mix(A, 74, "white")} to={mix(A, 54, DEEP)} diagonal />}
            <Glow id={`${uid}-glow`} color={SUPPORT} cx={0.8} cy={0.16} r={0.56} opacity={dark ? 0.12 : 0.3} />
          </>
        ),
        body: (
          <>
            {canvas(`${uid}-glow`)}
            {glyph(11, { color: dark ? BRIGHT : "#fff", accent: dark ? BRIGHT : "#fff" })}
          </>
        ),
      };
    case "leaf":
      return {
        defs: dark ? nightBg : <Linear id={bg} from={mix(DEEP, 78, A)} to={mix(DEEP, 70, NIGHT)} />,
        body: glyph(11.5, { color: BRIGHT, accent: dark ? PAPER : "#fff" }),
      };
    case "twenty":
      return {
        defs: dark ? nightBg : <Linear id={bg} from={A} to={mix(A, 90, DEEP)} />,
        body: glyph(11, { color: dark ? PAPER : "#fff", accent: dark ? BRIGHT : DEEP }),
      };
  }
}

type IconArtProps = { id: LogoId; size?: number; appearance?: Appearance; className?: string; style?: CSSProperties; title?: string };

/** An app icon, drawn the way macOS shows it in the Dock and Finder. */
export function AppIconArt({ id, size = 128, appearance = "default", className, style, title }: IconArtProps) {
  const uid = useSvgId();
  if (id === "current") {
    return (
      // eslint-disable-next-line @next/next/no-img-element -- static export, no image server
      <img
        src={appIconPng.src}
        width={size}
        height={size}
        alt={title ?? ""}
        aria-hidden={title ? undefined : true}
        className={className}
        style={{ width: size, height: size, ...style }}
      />
    );
  }
  const dark = appearance === "dark";
  const t = tile(id, uid, dark);
  return (
    <svg
      viewBox="0 0 1024 1024"
      width={size}
      height={size}
      className={className}
      style={style}
      role={title ? "img" : undefined}
      aria-label={title}
      aria-hidden={title ? undefined : true}
    >
      <defs>
        <clipPath id={`${uid}-body`}>
          <path d={BODY} />
        </clipPath>
        <filter id={`${uid}-shadow`} x="-10%" y="-10%" width="120%" height="125%">
          <feDropShadow dx="0" dy="14" stdDeviation="16" floodColor="#000" floodOpacity="0.28" />
        </filter>
        <linearGradient id={`${uid}-edge`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#fff" stopOpacity={dark ? 0.16 : 0.42} />
          <stop offset="0.5" stopColor="#fff" stopOpacity="0" />
        </linearGradient>
        {t.defs}
      </defs>
      <g filter={`url(#${uid}-shadow)`}>
        <path d={BODY} fill={`url(#${uid}-bg)`} />
      </g>
      <g clipPath={`url(#${uid}-body)`}>{t.body}</g>
      {/* A hairline highlight along the top edge, like the system icons. */}
      <path d={BODY} fill="none" stroke={`url(#${uid}-edge)`} strokeWidth="5" />
    </svg>
  );
}

/** The menu bar item: the one-colour mark at text size, next to the time left. */
export function MenubarItem({ id, time = "12:34", className }: { id: LogoId; time?: string; className?: string }) {
  return (
    <span className={className} style={{ display: "inline-flex", alignItems: "center", gap: 5 }}>
      <Mark id={id} size={16} />
      <span className="font-mono text-[12.5px] tabular-nums">{time}</span>
    </span>
  );
}
