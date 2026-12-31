/*
 * Brand directions for Eyezen, shown on /brand and switchable live with the
 * brand lab panel. Everything here is plain data so the panel, the boards and
 * the generated CSS read from one source. Logos live in lib/brand/logos.ts.
 */

import { type LogoId, isLogoId } from "@/lib/brand/logos";

export type { LogoId } from "@/lib/brand/logos";

export type FontRole = "display" | "body" | "mono";

export type BrandFont = {
  id: string;
  name: string;
  /** CSS custom property set by next/font (see lib/brand/fonts.ts). System faces have none. */
  cssVar?: string;
  roles: FontRole[];
  fallback: string;
  /** Why this face, in a sentence. */
  note: string;
  /** Headline tuning: tracking and variable-axis settings. */
  tracking?: string;
  variation?: string;
  weight?: number;
};

const SANS = "ui-sans-serif, system-ui, sans-serif";
const SERIF = "Georgia, serif";
const MONO = "ui-monospace, monospace";

export const fonts: BrandFont[] = [
  { id: "geist", name: "Geist", cssVar: "--font-geist-sans-base", roles: ["display", "body"], fallback: SANS, note: "Vercel's neutral grotesk. Close to San Francisco, so the site feels like macOS.", tracking: "-0.04em", weight: 500 },
  { id: "system", name: "San Francisco (system)", roles: ["display", "body"], fallback: '-apple-system, BlinkMacSystemFont, "SF Pro Display", "SF Pro Text", system-ui, sans-serif', note: "The Mac's own typeface, so the site and the app read as one. Other systems show their own UI font.", tracking: "-0.03em", weight: 600 },
  { id: "lexend", name: "Lexend", cssVar: "--font-lexend", roles: ["display", "body"], fallback: SANS, note: "Drawn to reduce visual stress and make reading easier. A typeface with the same job as the app.", tracking: "-0.035em", weight: 500 },
  { id: "atkinson", name: "Atkinson Hyperlegible Next", cssVar: "--font-atkinson", roles: ["body", "display"], fallback: SANS, note: "Made by the Braille Institute for low-vision readers: every letter is built not to be mistaken for another.", tracking: "-0.02em", weight: 600 },
  { id: "figtree", name: "Figtree", cssVar: "--font-figtree", roles: ["body", "display"], fallback: SANS, note: "A friendly geometric sans with open shapes that stay clear at small sizes.", tracking: "-0.03em", weight: 600 },
  { id: "nunito", name: "Nunito", cssVar: "--font-nunito", roles: ["display", "body"], fallback: SANS, note: "Rounded ends throughout, like the SF Rounded digits in the app's timer.", tracking: "-0.025em", weight: 750 },
  { id: "instrument-sans", name: "Instrument Sans", cssVar: "--font-instrument-sans", roles: ["body", "display"], fallback: SANS, note: "Precise and slightly condensed; the sans companion to Instrument Serif.", tracking: "-0.03em", weight: 600 },
  { id: "bricolage", name: "Bricolage Grotesque", cssVar: "--font-bricolage", roles: ["display"], fallback: SANS, note: "A grotesque with ink traps and a little wobble; at headline sizes its optical cut gets tighter and bolder.", tracking: "-0.04em", variation: '"opsz" 96', weight: 650 },
  { id: "funnel-display", name: "Funnel Display", cssVar: "--font-funnel-display", roles: ["display"], fallback: SANS, note: "Optical, slightly lens-like curves; it bends where you expect it to be straight.", tracking: "-0.035em", weight: 500 },
  { id: "funnel-sans", name: "Funnel Sans", cssVar: "--font-funnel-sans", roles: ["body"], fallback: SANS, note: "The text companion to Funnel Display: calm, even and a little technical." },
  { id: "host-grotesk", name: "Host Grotesk", cssVar: "--font-host-grotesk", roles: ["display", "body"], fallback: SANS, note: "A warm, slightly squarish grotesk with a confident bold.", tracking: "-0.035em", weight: 600 },
  { id: "fraunces", name: "Fraunces", cssVar: "--font-fraunces", roles: ["display"], fallback: SERIF, note: "A soft old-style serif. Its rounded terminals read as gentle, like a closed eye.", tracking: "-0.025em", variation: '"SOFT" 100, "opsz" 96', weight: 450 },
  { id: "newsreader", name: "Newsreader", cssVar: "--font-newsreader", roles: ["display", "body"], fallback: SERIF, note: "A reading serif with optical sizes: fine and elegant in headlines, sturdy in text.", tracking: "-0.025em", variation: '"opsz" 72', weight: 500 },
  { id: "instrument-serif", name: "Instrument Serif", cssVar: "--font-instrument-serif", roles: ["display"], fallback: SERIF, note: "A condensed editorial serif for headlines only.", tracking: "-0.015em", weight: 400 },
  { id: "geist-mono", name: "Geist Mono", cssVar: "--font-geist-mono-base", roles: ["mono"], fallback: MONO, note: "Timers and data in Geist's monospace." },
  { id: "system-mono", name: "SF Mono (system)", roles: ["mono"], fallback: 'ui-monospace, "SF Mono", SFMono-Regular, Menlo, monospace', note: "The Mac's monospace where the browser offers it; Menlo otherwise." },
  { id: "atkinson-mono", name: "Atkinson Hyperlegible Mono", cssVar: "--font-atkinson-mono", roles: ["mono"], fallback: MONO, note: "The hyperlegible family's monospace: 0 and O, 1 and l never collide." },
  { id: "fragment-mono", name: "Fragment Mono", cssVar: "--font-fragment-mono", roles: ["mono"], fallback: MONO, note: "A monospace cut of Helvetica, quiet in numbers." },
  { id: "jetbrains-mono", name: "JetBrains Mono", cssVar: "--font-jetbrains-mono", roles: ["mono"], fallback: MONO, note: "Tall, sturdy digits made for screens." },
  { id: "martian-mono", name: "Martian Mono", cssVar: "--font-martian-mono", roles: ["mono"], fallback: MONO, note: "Wide and technical; timers look like instruments." },
  { id: "ibm-plex-mono", name: "IBM Plex Mono", cssVar: "--font-ibm-plex-mono", roles: ["mono"], fallback: MONO, note: "IBM's monospace: humane, with a slightly old-school typewriter feel." },
];

export const fontById = (id: string) => fonts.find((f) => f.id === id) ?? fonts[0];
export const fontStack = (f: BrandFont) => (f.cssVar ? `var(${f.cssVar}), ${f.fallback}` : f.fallback);
export const fontsFor = (role: FontRole) => fonts.filter((f) => f.roles.includes(role));

/** The colours a palette is built from. Everything else is mixed from these. */
type Scheme = {
  background: string;
  surface: string;
  surface2: string;
  surface3: string;
  border: string;
  borderStrong: string;
  foreground: string;
  muted: string;
  faint: string;
  /** Fills: rings, dots, bars. */
  primary: string;
  /** Text and button backgrounds (AA on the background). */
  primaryInk: string;
  /** Text on a primary-ink button. */
  primaryForeground: string;
  primaryDeep: string;
  /** A second, supporting colour for wallpapers and illustrations. */
  support: string;
};

export type Swatch = { name: string; hex: string; role: string };

export type Palette = {
  id: string;
  name: string;
  /** A sentence on the mood. */
  note: string;
  light: Scheme;
  dark: Scheme;
  /** The named colours shown on the board. */
  swatches: Swatch[];
};

export const palettes: Palette[] = [
  {
    id: "current",
    name: "Today",
    note: "The green and warm greys of the product screens, as the site has them.",
    light: {
      background: "#fafaf9", surface: "#ffffff", surface2: "#f5f5f4", surface3: "#eeedeb", border: "#e7e5e4", borderStrong: "#d6d3d1",
      foreground: "#1c1917", muted: "#6b6560", faint: "#a29c96",
      primary: "#16a34a", primaryInk: "#15803d", primaryForeground: "#ffffff", primaryDeep: "#14532d", support: "#2a78d6",
    },
    dark: {
      background: "#0e0d0c", surface: "#161514", surface2: "#1c1b19", surface3: "#252321", border: "#292725", borderStrong: "#3a3735",
      foreground: "#f5f5f4", muted: "#a8a29e", faint: "#6f6964",
      primary: "#4ade80", primaryInk: "#4ade80", primaryForeground: "#052e16", primaryDeep: "#bbf7d0", support: "#3987e5",
    },
    swatches: [
      { name: "Green", hex: "#16A34A", role: "Accent" },
      { name: "Stone", hex: "#1C1917", role: "Ink" },
      { name: "Chalk", hex: "#FAFAF9", role: "Paper" },
      { name: "Night", hex: "#0E0D0C", role: "Dark background" },
      { name: "Mint", hex: "#4ADE80", role: "Accent on dark" },
    ],
  },
  {
    id: "leaf",
    name: "Leaf",
    note: "Green carried into the greys, so the whole page feels planted.",
    light: {
      background: "#f4f8f5", surface: "#ffffff", surface2: "#ecf2ee", surface3: "#e1eae4", border: "#dce6df", borderStrong: "#c5d4ca",
      foreground: "#0f2a1d", muted: "#4d6357", faint: "#8ea196",
      primary: "#1aa553", primaryInk: "#137a3c", primaryForeground: "#ffffff", primaryDeep: "#0d3b22", support: "#7cc6a0",
    },
    dark: {
      background: "#0a1410", surface: "#0f1b16", surface2: "#14231d", surface3: "#1b2d25", border: "#1d2e26", borderStrong: "#2b4237",
      foreground: "#e7f3ec", muted: "#9ab4a6", faint: "#617a6d",
      primary: "#4fe08a", primaryInk: "#4fe08a", primaryForeground: "#04281a", primaryDeep: "#c3f5d6", support: "#2d7a55",
    },
    swatches: [
      { name: "Leaf", hex: "#1AA553", role: "Accent" },
      { name: "Pine", hex: "#0F2A1D", role: "Ink" },
      { name: "Mist", hex: "#F4F8F5", role: "Paper" },
      { name: "Moss", hex: "#7CC6A0", role: "Support" },
      { name: "Fern", hex: "#137A3C", role: "Text on paper" },
    ],
  },
  {
    id: "sage",
    name: "Sage",
    note: "Muted, grey-green and low in contrast, the way a break should feel.",
    light: {
      background: "#f4f6f2", surface: "#ffffff", surface2: "#edf0ea", surface3: "#e3e8df", border: "#dfe4da", borderStrong: "#c9d1c2",
      foreground: "#1d2620", muted: "#56625a", faint: "#949e96",
      primary: "#5f8f6b", primaryInk: "#44704f", primaryForeground: "#ffffff", primaryDeep: "#24402d", support: "#c9a86a",
    },
    dark: {
      background: "#0f1311", surface: "#151a17", surface2: "#1b211d", surface3: "#232a25", border: "#252c27", borderStrong: "#354039",
      foreground: "#e9eee9", muted: "#a3aea5", faint: "#69746b",
      primary: "#8fc29b", primaryInk: "#9fcfab", primaryForeground: "#10261a", primaryDeep: "#d4ebd9", support: "#d8bb7f",
    },
    swatches: [
      { name: "Sage", hex: "#5F8F6B", role: "Accent" },
      { name: "Forest", hex: "#1D2620", role: "Ink" },
      { name: "Fog", hex: "#F4F6F2", role: "Paper" },
      { name: "Wheat", hex: "#C9A86A", role: "Support" },
      { name: "Fern", hex: "#44704F", role: "Text on paper" },
    ],
  },
  {
    id: "lagoon",
    name: "Lagoon",
    note: "Fresh teal and sky blue: clear water, clear eyes.",
    light: {
      background: "#f3f8f8", surface: "#ffffff", surface2: "#eaf3f3", surface3: "#ddedec", border: "#d9e8e7", borderStrong: "#c0d6d4",
      foreground: "#0b1f24", muted: "#4a6166", faint: "#8ca2a5",
      primary: "#14b8a6", primaryInk: "#0f766e", primaryForeground: "#ffffff", primaryDeep: "#134e4a", support: "#38bdf8",
    },
    dark: {
      background: "#061417", surface: "#0b1c20", surface2: "#102428", surface3: "#163035", border: "#16302f", borderStrong: "#234542",
      foreground: "#e6f6f4", muted: "#9cc0bd", faint: "#5f807d",
      primary: "#2dd4bf", primaryInk: "#2dd4bf", primaryForeground: "#042f2e", primaryDeep: "#ccfbf1", support: "#38bdf8",
    },
    swatches: [
      { name: "Lagoon", hex: "#14B8A6", role: "Accent" },
      { name: "Deep water", hex: "#0B1F24", role: "Ink" },
      { name: "Sea glass", hex: "#F3F8F8", role: "Paper" },
      { name: "Sky", hex: "#38BDF8", role: "Support" },
      { name: "Kelp", hex: "#0F766E", role: "Text on paper" },
    ],
  },
  {
    id: "distance",
    name: "Distance",
    note: "Far things look blue. A clear-sky blue with a low sun.",
    light: {
      background: "#f5f8ff", surface: "#ffffff", surface2: "#edf2fe", surface3: "#e2e9fb", border: "#dce4f7", borderStrong: "#c4d0ee",
      foreground: "#0d1b3d", muted: "#4b5878", faint: "#8e99b6",
      primary: "#3b6cf6", primaryInk: "#2450d6", primaryForeground: "#ffffff", primaryDeep: "#13277a", support: "#ffb547",
    },
    dark: {
      background: "#0a1022", surface: "#0f172e", surface2: "#141e3a", surface3: "#1b2748", border: "#1e2a4a", borderStrong: "#2c3c63",
      foreground: "#e8eeff", muted: "#a3b1d6", faint: "#66739a",
      primary: "#7ea2ff", primaryInk: "#92b1ff", primaryForeground: "#0a1433", primaryDeep: "#d6e2ff", support: "#ffb547",
    },
    swatches: [
      { name: "Distance blue", hex: "#3B6CF6", role: "Accent" },
      { name: "Night ink", hex: "#0D1B3D", role: "Ink" },
      { name: "Clear sky", hex: "#F5F8FF", role: "Paper" },
      { name: "Low sun", hex: "#FFB547", role: "Support, used sparingly" },
      { name: "Deep blue", hex: "#2450D6", role: "Text on paper" },
    ],
  },
  {
    id: "dusk",
    name: "Dusk",
    note: "Violet evening light with a moonlit yellow.",
    light: {
      background: "#f8f7fc", surface: "#ffffff", surface2: "#f1effa", surface3: "#e8e4f6", border: "#e4e0f3", borderStrong: "#cfc8ea",
      foreground: "#1e1934", muted: "#5a5476", faint: "#9b95b5",
      primary: "#7c6cf2", primaryInk: "#5b49db", primaryForeground: "#ffffff", primaryDeep: "#2e2473", support: "#ffd866",
    },
    dark: {
      background: "#110e1f", surface: "#17132a", surface2: "#1d1834", surface3: "#251f42", border: "#272143", borderStrong: "#362e5c",
      foreground: "#efecfb", muted: "#ada6cf", faint: "#6f6894",
      primary: "#a99cff", primaryInk: "#b7acff", primaryForeground: "#17103a", primaryDeep: "#e2dcff", support: "#ffd866",
    },
    swatches: [
      { name: "Dusk violet", hex: "#7C6CF2", role: "Accent" },
      { name: "Midnight", hex: "#1E1934", role: "Ink" },
      { name: "Lilac paper", hex: "#F8F7FC", role: "Paper" },
      { name: "Moonlight", hex: "#FFD866", role: "Support, used sparingly" },
      { name: "Iris", hex: "#5B49DB", role: "Text on paper" },
    ],
  },
  {
    id: "graphite",
    name: "Graphite",
    note: "Monochrome, like a well-made tool, with one amber signal.",
    light: {
      background: "#f7f7f8", surface: "#ffffff", surface2: "#f0f0f2", surface3: "#e7e7ea", border: "#e3e3e7", borderStrong: "#cdcdd3",
      foreground: "#141416", muted: "#5f5f68", faint: "#9d9da6",
      primary: "#2b2b31", primaryInk: "#18181b", primaryForeground: "#ffffff", primaryDeep: "#000000", support: "#f5a524",
    },
    dark: {
      background: "#0c0c0e", surface: "#141417", surface2: "#1a1a1e", surface3: "#232328", border: "#26262b", borderStrong: "#37373e",
      foreground: "#f4f4f5", muted: "#a1a1aa", faint: "#686870",
      primary: "#ededef", primaryInk: "#f4f4f5", primaryForeground: "#111113", primaryDeep: "#ffffff", support: "#f5b342",
    },
    swatches: [
      { name: "Graphite", hex: "#2B2B31", role: "Accent" },
      { name: "Paper", hex: "#F7F7F8", role: "Paper" },
      { name: "Signal", hex: "#F5A524", role: "Support, for the time left" },
      { name: "Night", hex: "#0C0C0E", role: "Dark background" },
      { name: "Silver", hex: "#A1A1AA", role: "Muted text on dark" },
    ],
  },
  {
    id: "lamplight",
    name: "Lamplight",
    note: "Warm amber for late hours, like Night Shift for the whole page.",
    light: {
      background: "#faf8f5", surface: "#ffffff", surface2: "#f4f1ec", surface3: "#ebe6df", border: "#e8e2da", borderStrong: "#d5ccc0",
      foreground: "#231a10", muted: "#6b5f51", faint: "#a5998b",
      primary: "#e08a00", primaryInk: "#a35f00", primaryForeground: "#ffffff", primaryDeep: "#4a2a00", support: "#4f7cff",
    },
    dark: {
      background: "#120e09", surface: "#1a140d", surface2: "#211a11", surface3: "#2a2117", border: "#2c2318", borderStrong: "#3f3324",
      foreground: "#f7efe4", muted: "#bfae98", faint: "#7d6e5c",
      primary: "#ffb340", primaryInk: "#ffbd5a", primaryForeground: "#2a1800", primaryDeep: "#ffe2b3", support: "#7f9cff",
    },
    swatches: [
      { name: "Amber", hex: "#E08A00", role: "Accent" },
      { name: "Walnut", hex: "#231A10", role: "Ink" },
      { name: "Lampshade", hex: "#FAF8F5", role: "Paper" },
      { name: "Evening blue", hex: "#4F7CFF", role: "Support, used sparingly" },
      { name: "Bronze", hex: "#A35F00", role: "Text on paper" },
    ],
  },
  {
    id: "tomato",
    name: "Tomato",
    note: "Pomodoro red with a leaf green, for the focus timer at Eyezen's heart.",
    light: {
      background: "#faf9f9", surface: "#ffffff", surface2: "#f4f2f2", surface3: "#ebe8e8", border: "#e8e4e4", borderStrong: "#d4cdcd",
      foreground: "#1f1414", muted: "#665a5a", faint: "#a39696",
      primary: "#e5484d", primaryInk: "#c62a31", primaryForeground: "#ffffff", primaryDeep: "#5c0f13", support: "#2f9e6b",
    },
    dark: {
      background: "#130c0c", surface: "#1b1212", surface2: "#221717", surface3: "#2c1e1e", border: "#2e2020", borderStrong: "#432e2e",
      foreground: "#f9eded", muted: "#c4a9a9", faint: "#806868",
      primary: "#ff6b6b", primaryInk: "#ff7b7b", primaryForeground: "#2b0507", primaryDeep: "#ffd1d1", support: "#45c08a",
    },
    swatches: [
      { name: "Tomato", hex: "#E5484D", role: "Accent" },
      { name: "Charcoal", hex: "#1F1414", role: "Ink" },
      { name: "Plate", hex: "#FAF9F9", role: "Paper" },
      { name: "Stem", hex: "#2F9E6B", role: "Support" },
      { name: "Paste", hex: "#C62A31", role: "Text on paper" },
    ],
  },
  {
    id: "blush",
    name: "Blush",
    note: "Rose and violet: warm and personal rather than clinical.",
    light: {
      background: "#fbf7f8", surface: "#ffffff", surface2: "#f6eff1", surface3: "#efe4e8", border: "#ece2e5", borderStrong: "#dccbd1",
      foreground: "#2a1520", muted: "#6e5662", faint: "#ab97a1",
      primary: "#e0578a", primaryInk: "#b83467", primaryForeground: "#ffffff", primaryDeep: "#5a1530", support: "#7b61ff",
    },
    dark: {
      background: "#140b10", surface: "#1c1117", surface2: "#23161d", surface3: "#2d1d26", border: "#2f1f28", borderStrong: "#45303b",
      foreground: "#fbecf2", muted: "#c9a7b6", faint: "#866876",
      primary: "#ff7aa8", primaryInk: "#ff8db5", primaryForeground: "#2e0616", primaryDeep: "#ffd3e3", support: "#9d8cff",
    },
    swatches: [
      { name: "Blush", hex: "#E0578A", role: "Accent" },
      { name: "Plum", hex: "#2A1520", role: "Ink" },
      { name: "Petal", hex: "#FBF7F8", role: "Paper" },
      { name: "Violet", hex: "#7B61FF", role: "Support" },
      { name: "Raspberry", hex: "#B83467", role: "Text on paper" },
    ],
  },
];

export const paletteById = (id: string) => palettes.find((p) => p.id === id) ?? palettes[0];

export type Direction = {
  id: string;
  name: string;
  /** One sentence: the idea behind the look. */
  idea: string;
  concept: string;
  keywords: string[];
  palette: string;
  display: string;
  body: string;
  mono: string;
  icon: LogoId;
  /** How the wordmark is set. */
  wordmark: { text: string; weight: number; tracking: string };
};

export const directions: Direction[] = [
  {
    id: "current",
    name: "Today",
    idea: "What ships now, for comparison.",
    concept: "Cream lines that loosen into dots, on an ink tile, the same mark in the app and on the site. The colour and type here are the product screens' green and Geist; the site itself uses flat cream, ink and leaf with Newsreader titles.",
    keywords: ["Lines to dots", "Cream and ink"],
    palette: "current",
    display: "geist",
    body: "geist",
    mono: "geist-mono",
    icon: "current",
    wordmark: { text: "Eyezen", weight: 500, tracking: "-0.01em" },
  },
  {
    id: "ring",
    name: "Ring",
    idea: "The break timer around a pupil, everywhere.",
    concept: "The menu bar ring becomes the brand. The same shape is the app icon, the favicon, the menu bar item and the notch island, so people learn one thing. It keeps Geist and the green, cleaned up: the colour moves off near-black onto a green-tinted ink.",
    keywords: ["Native", "Precise", "Quiet"],
    palette: "leaf",
    display: "geist",
    body: "geist",
    mono: "geist-mono",
    icon: "ring",
    wordmark: { text: "Eyezen", weight: 600, tracking: "-0.03em" },
  },
  {
    id: "lowercase",
    name: "Lowercase",
    idea: "Typographic and quiet, like a well-made tool.",
    concept: "The e is the brand: the timer ring opened up into a letter, with the horizon as its bar. Graphite keeps the site monochrome so the one amber signal stands out. Bricolage Grotesque gives headlines some ink-trap character, and Martian Mono makes the timer read like an instrument.",
    keywords: ["Typographic", "Monochrome", "Tool-like"],
    palette: "graphite",
    display: "bricolage",
    body: "instrument-sans",
    mono: "martian-mono",
    icon: "lowercase",
    wordmark: { text: "eyezen", weight: 650, tracking: "-0.045em" },
  },
  {
    id: "enso",
    name: "Ensō",
    idea: "Calm, brushed and a little hand-made.",
    concept: "An ensō is a circle drawn in one breath, a Zen practice of letting go of perfection. Here it frames a pupil at rest. Sage greens and soft paper keep everything low in contrast, the way a break should feel, and a reading serif carries the headlines.",
    keywords: ["Calm", "Hand-made", "Soft"],
    palette: "sage",
    display: "newsreader",
    body: "figtree",
    mono: "ibm-plex-mono",
    icon: "enso",
    wordmark: { text: "Eyezen", weight: 500, tracking: "-0.02em" },
  },
  {
    id: "island",
    name: "Island",
    idea: "Built for the notch, set in the Mac's own type.",
    concept: "On newer Macs Eyezen lives in the notch, so the icon shows exactly that: the island hanging from the menu bar with the timer inside. The site uses San Francisco, the system typeface, so the page and the app read as one thing. Lagoon teal keeps it fresh without leaning on green.",
    keywords: ["Native", "Literal", "Fresh"],
    palette: "lagoon",
    display: "system",
    body: "system",
    mono: "system-mono",
    icon: "island",
    wordmark: { text: "Eyezen", weight: 600, tracking: "-0.02em" },
  },
  {
    id: "pause",
    name: "Pause",
    idea: "Friendly and bold: a pause button for your eyes.",
    concept: "The eye's pupil is a pause sign, which says what the app does at a glance. Tomato red nods to the Pomodoro timers Eyezen's focus sessions grew from, with a leaf green to balance it. Nunito's rounded letters match the SF Rounded digits in the app's timer.",
    keywords: ["Friendly", "Bold", "Playful"],
    palette: "tomato",
    display: "nunito",
    body: "nunito",
    mono: "jetbrains-mono",
    icon: "pause",
    wordmark: { text: "eyezen", weight: 800, tracking: "-0.03em" },
  },
  {
    id: "glance",
    name: "Glance",
    idea: "Look away, beautifully.",
    concept: "An eye glancing up and away from the screen, the one habit Eyezen exists to build. Blush and violet make it warm and personal rather than clinical, and Instrument Serif headlines give it an editorial voice, paired with its sans for text.",
    keywords: ["Warm", "Editorial", "Personal"],
    palette: "blush",
    display: "instrument-serif",
    body: "instrument-sans",
    mono: "geist-mono",
    icon: "glance",
    wordmark: { text: "Eyezen", weight: 400, tracking: "-0.01em" },
  },
  {
    id: "far",
    name: "Far Point",
    idea: "Distant things look blue. Look far.",
    concept: "The 20-20-20 rule asks you to look at something far away, and far things turn blue in the air. The mark is an eye whose lower lid is the horizon, with the sun resting on it. The type was made for reading comfort: Lexend to reduce visual stress, Atkinson Hyperlegible for low vision.",
    keywords: ["Clear", "Open", "Far"],
    palette: "distance",
    display: "lexend",
    body: "atkinson",
    mono: "atkinson-mono",
    icon: "far",
    wordmark: { text: "eyezen", weight: 500, tracking: "-0.04em" },
  },
  {
    id: "blink",
    name: "Blink",
    idea: "The closed eye: what a break looks like.",
    concept: "A single lid curve with three lashes, drawn like a calm smile. It's what your eyes do during a break, and it reads as rest rather than as surveillance, which matters for an app that watches your screen time. Dusk colours and a soft serif keep it human.",
    keywords: ["Gentle", "Restful", "Human"],
    palette: "dusk",
    display: "fraunces",
    body: "figtree",
    mono: "fragment-mono",
    icon: "blink",
    wordmark: { text: "Eyezen", weight: 500, tracking: "-0.02em" },
  },
];

export const directionById = (id: string) => directions.find((d) => d.id === id) ?? directions[0];

/** How the logo shows in the navbar and footer: the app icon, or the flat mark. */
export type LogoStyle = "tile" | "mark";
export type WordmarkCase = "title" | "lower";

/** What the brand lab applies to the page. */
export type BrandSelection = {
  direction: string;
  palette: string;
  display: string;
  body: string;
  mono: string;
  icon: LogoId;
  logoStyle: LogoStyle;
  wordmark: WordmarkCase;
};

export const defaultSelection: BrandSelection = {
  direction: "current",
  palette: "current",
  display: "geist",
  body: "geist",
  mono: "geist-mono",
  icon: "current",
  logoStyle: "tile",
  wordmark: "title",
};

export function selectionFor(direction: Direction): BrandSelection {
  return {
    direction: direction.id,
    palette: direction.palette,
    display: direction.display,
    body: direction.body,
    mono: direction.mono,
    icon: direction.icon,
    logoStyle: "tile",
    wordmark: direction.wordmark.text === direction.wordmark.text.toLowerCase() ? "lower" : "title",
  };
}

/** Drops anything unknown (an old saved choice, a mistyped link) back to the default. */
export function sanitizeSelection(s: Partial<Record<keyof BrandSelection, string>>): BrandSelection {
  const font = (id: string | undefined, role: FontRole, fallback: string) =>
    id && fonts.some((f) => f.id === id && f.roles.includes(role)) ? id : fallback;
  return {
    direction: s.direction ?? defaultSelection.direction,
    palette: s.palette && palettes.some((p) => p.id === s.palette) ? s.palette : defaultSelection.palette,
    display: font(s.display, "display", defaultSelection.display),
    body: font(s.body, "body", defaultSelection.body),
    mono: font(s.mono, "mono", defaultSelection.mono),
    icon: s.icon && isLogoId(s.icon) ? s.icon : defaultSelection.icon,
    logoStyle: s.logoStyle === "mark" ? "mark" : "tile",
    wordmark: s.wordmark === "lower" ? "lower" : "title",
  };
}

/** The wordmark as the selection sets it, with a preset's weight and tracking while one is active. */
export function wordmarkFor(s: BrandSelection) {
  const preset = directions.find((d) => d.id === s.direction)?.wordmark;
  return {
    text: s.wordmark === "lower" ? "eyezen" : "Eyezen",
    weight: preset?.weight ?? (s.display === "geist" ? 600 : (fontById(s.display).weight ?? 600)),
    tracking: preset?.tracking ?? "-0.025em",
  };
}

function schemeVars(s: Scheme, dark: boolean): string {
  const mix = (a: string, pct: number, b: string) => `color-mix(in oklab, ${a} ${pct}%, ${b})`;
  return [
    `--background: ${s.background}`,
    `--surface: ${s.surface}`,
    `--surface-2: ${s.surface2}`,
    `--surface-3: ${s.surface3}`,
    `--border: ${s.border}`,
    `--border-strong: ${s.borderStrong}`,
    `--foreground: ${s.foreground}`,
    `--muted-foreground: ${s.muted}`,
    `--faint-foreground: ${s.faint}`,
    `--primary: ${s.primary}`,
    `--primary-ink: ${s.primaryInk}`,
    `--primary-foreground: ${s.primaryForeground}`,
    `--primary-soft: ${mix(s.primary, dark ? 14 : 11, "transparent")}`,
    `--primary-deep: ${s.primaryDeep}`,
    `--primary-glow: ${dark ? mix(s.primary, 38, "transparent") : mix(s.primary, 0, "transparent")}`,
    `--ring: ${s.primary}`,
    `--series-code: ${s.primary}`,
    `--heat-0: ${mix(s.primary, dark ? 8 : 7, s.surface2)}`,
    `--heat-1: ${mix(s.primary, dark ? 30 : 28, s.surface)}`,
    `--heat-2: ${mix(s.primary, dark ? 55 : 62, s.surface)}`,
    `--heat-3: ${s.primary}`,
    `--heat-4: ${dark ? s.primaryDeep : mix(s.primary, 60, s.primaryDeep)}`,
    `--wall-1: ${mix(s.primary, dark ? 10 : 12, s.background)}`,
    `--wall-2: ${mix(s.primary, dark ? 34 : 30, s.background)}`,
    `--wall-3: ${mix(s.support, dark ? 18 : 22, s.background)}`,
    `--wall-4: ${mix(s.support, dark ? 8 : 14, s.background)}`,
    `--menubar-ink: ${s.foreground}`,
  ].join("; ");
}

/** Colours the app icons draw with. They don't change with dark mode: an icon looks the same on any page. */
function iconVars(p: Palette): string {
  return [
    `--brand-accent: ${p.light.primary}`,
    `--brand-accent-deep: ${p.light.primaryDeep}`,
    `--brand-accent-bright: ${p.dark.primary}`,
    `--brand-support: ${p.light.support}`,
    `--brand-paper: ${p.light.background}`,
    `--brand-ink: ${p.light.foreground}`,
    `--brand-night: ${p.dark.background}`,
  ].join("; ");
}

/**
 * CSS for every palette and font choice, keyed by data attributes. Works on
 * <html> for the whole site and on any element, so /brand can show several
 * directions side by side.
 */
export function brandCss(): string {
  const rules: string[] = [`:root { ${iconVars(palettes[0])}; }`];
  for (const p of palettes) {
    const sel = `[data-brand-palette="${p.id}"]`;
    if (p.id === "current") {
      // The site's own tokens cover the page; this is for sections on /brand set in today's colours.
      rules.push(`${sel}:not(:root) { ${schemeVars(p.light, false)}; ${iconVars(p)}; }`);
      rules.push(
        `.dark ${sel}:not(:root):not([data-brand-scheme="light"]), ${sel}:not(:root)[data-brand-scheme="dark"] { ${schemeVars(p.dark, true)}; }`,
      );
      continue;
    }
    // A `:root[...]` form, which outranks the site's own `:root` and `.dark`
    // tokens, and a plain `[...]` form for sections on /brand.
    rules.push(`:root${sel}, ${sel} { ${schemeVars(p.light, false)}; ${iconVars(p)}; }`);
    rules.push(
      `:root.dark${sel}, .dark ${sel}:not([data-brand-scheme="light"]), ${sel}[data-brand-scheme="dark"] { ${schemeVars(p.dark, true)}; }`,
    );
    rules.push(`${sel} [data-slot="button"].bg-primary-ink:hover { background-color: color-mix(in oklab, var(--primary-ink) 86%, black); }`);
    rules.push(`.dark${sel} [data-slot="button"].bg-primary-ink:hover { background-color: color-mix(in oklab, var(--primary-ink) 82%, white); }`);
  }
  const at = (attr: string) => `:root${attr}, ${attr}`;
  for (const f of fonts) {
    const stack = fontStack(f);
    if (f.roles.includes("body")) rules.push(`${at(`[data-brand-body="${f.id}"]`)} { --font-geist-sans: ${stack}; }`);
    if (f.roles.includes("mono")) rules.push(`${at(`[data-brand-mono="${f.id}"]`)} { --font-geist-mono: ${stack}; }`);
    if (f.roles.includes("display")) {
      rules.push(
        `${at(`[data-brand-display="${f.id}"]`)} { --brand-display: ${stack}; --brand-display-tracking: ${f.tracking ?? "-0.03em"}; --brand-display-weight: ${f.weight ?? 500}; --brand-display-variation: ${f.variation ?? "normal"}; }`,
      );
    }
  }
  // Headlines take the display face once one is chosen.
  rules.push(
    `[data-brand-display]:not([data-brand-display="geist"]) :is(h1, h2, .brand-display) { font-family: var(--brand-display); letter-spacing: var(--brand-display-tracking); font-weight: var(--brand-display-weight); font-variation-settings: var(--brand-display-variation); }`,
  );
  return rules.join("\n");
}
