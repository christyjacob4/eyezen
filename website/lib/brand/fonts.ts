import {
  Atkinson_Hyperlegible_Mono,
  Atkinson_Hyperlegible_Next,
  Bricolage_Grotesque,
  Figtree,
  Fragment_Mono,
  Fraunces,
  Funnel_Display,
  Funnel_Sans,
  Host_Grotesk,
  IBM_Plex_Mono,
  Instrument_Sans,
  Instrument_Serif,
  JetBrains_Mono,
  Lexend,
  Martian_Mono,
  Newsreader,
  Nunito,
} from "next/font/google";

/*
 * Typefaces the brand lab can switch between. Only Geist is used by the live
 * site; these load without preloading so they cost nothing until shown.
 */
const lexend = Lexend({ variable: "--font-lexend", subsets: ["latin"], display: "swap", preload: false });
const atkinson = Atkinson_Hyperlegible_Next({ variable: "--font-atkinson", subsets: ["latin"], display: "swap", preload: false, adjustFontFallback: false });
const atkinsonMono = Atkinson_Hyperlegible_Mono({ variable: "--font-atkinson-mono", subsets: ["latin"], display: "swap", preload: false, adjustFontFallback: false });
const fraunces = Fraunces({ variable: "--font-fraunces", subsets: ["latin"], axes: ["SOFT", "opsz"], display: "swap", preload: false });
const figtree = Figtree({ variable: "--font-figtree", subsets: ["latin"], display: "swap", preload: false });
const fragmentMono = Fragment_Mono({ variable: "--font-fragment-mono", subsets: ["latin"], weight: "400", display: "swap", preload: false });
const funnelDisplay = Funnel_Display({ variable: "--font-funnel-display", subsets: ["latin"], display: "swap", preload: false });
const funnelSans = Funnel_Sans({ variable: "--font-funnel-sans", subsets: ["latin"], display: "swap", preload: false });
const jetbrainsMono = JetBrains_Mono({ variable: "--font-jetbrains-mono", subsets: ["latin"], display: "swap", preload: false });
const hostGrotesk = Host_Grotesk({ variable: "--font-host-grotesk", subsets: ["latin"], display: "swap", preload: false });
const instrumentSerif = Instrument_Serif({ variable: "--font-instrument-serif", subsets: ["latin"], weight: "400", display: "swap", preload: false });
const instrumentSans = Instrument_Sans({ variable: "--font-instrument-sans", subsets: ["latin"], display: "swap", preload: false });
const bricolage = Bricolage_Grotesque({ variable: "--font-bricolage", subsets: ["latin"], axes: ["opsz"], display: "swap", preload: false });
const newsreader = Newsreader({ variable: "--font-newsreader", subsets: ["latin"], axes: ["opsz"], display: "swap", preload: false });
const nunito = Nunito({ variable: "--font-nunito", subsets: ["latin"], display: "swap", preload: false });
const martianMono = Martian_Mono({ variable: "--font-martian-mono", subsets: ["latin"], display: "swap", preload: false });
const ibmPlexMono = IBM_Plex_Mono({ variable: "--font-ibm-plex-mono", subsets: ["latin"], weight: ["400", "500"], display: "swap", preload: false });

export const brandFontVariables = [
  lexend,
  atkinson,
  atkinsonMono,
  fraunces,
  figtree,
  fragmentMono,
  funnelDisplay,
  funnelSans,
  jetbrainsMono,
  hostGrotesk,
  instrumentSerif,
  instrumentSans,
  bricolage,
  newsreader,
  nunito,
  martianMono,
  ibmPlexMono,
]
  .map((f) => f.variable)
  .join(" ");
