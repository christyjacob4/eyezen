import type { Metadata, Viewport } from "next";
import { Geist, Geist_Mono, Mona_Sans } from "next/font/google";
import localFont from "next/font/local";
import { DownloadHelp } from "@/components/home/download-help";
import { MotionProvider } from "@/components/motion-provider";
import { site, siteUrl } from "@/lib/site";
import "./globals.css";

/**
 * Headlines. Newsreader, trimmed with fontTools: the weights the site sets (300 to 400,
 * the optical size axis kept whole) and the Latin letters, digits and punctuation it uses,
 * 58 KB instead of 132 KB. Anything else falls back to the next face in the stack.
 * `instancer.instantiateVariableFont(font, {"wght": (300, 400)})`, then `fontTools.subset`
 * with unicodes U+20-7E, A0, A9, B7, D7, F7, 2013-2014, 2018-2019, 201C-201D, 2022, 2026, 2192.
 */
const newsreader = localFont({
  src: "./fonts/newsreader-latin.woff2",
  variable: "--font-headline",
  weight: "300 400",
  display: "swap",
  // Next would size the fallback from the trimmed file's letter widths; globals.css sizes it from
  // the full font, so the headline doesn't move when the real face arrives.
  adjustFontFallback: false,
});

/** Everything you read. */
const monaSans = Mona_Sans({
  variable: "--font-mona-sans",
  subsets: ["latin"],
  display: "swap",
});

// The app's own faces, for code and for the product screens. They sit below the fold, so they
// aren't preloaded, and globals.css only asks for them once the page has loaded.
const geistSans = Geist({
  variable: "--font-geist-sans-base",
  subsets: ["latin"],
  display: "swap",
  preload: false,
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono-base",
  subsets: ["latin"],
  display: "swap",
  preload: false,
});

const title = "Eyezen: give your eyes somewhere to go";

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  alternates: { canonical: "/" },
  title,
  description: site.description,
  applicationName: site.name,
  keywords: [
    "20-20-20 rule",
    "eye strain",
    "break reminder",
    "macOS menu bar app",
    "Pomodoro",
    "eye exercises",
    "time tracking",
    "free",
  ],
  authors: [{ name: "Eyezen contributors" }],
  openGraph: {
    type: "website",
    siteName: site.name,
    title,
    description: site.description,
    url: "/",
  },
  twitter: {
    card: "summary_large_image",
    title,
    description: site.description,
  },
};

export const viewport: Viewport = {
  themeColor: "#bbd4ff",
};

const loadedScript = `addEventListener("load",function(){document.documentElement.dataset.loaded=""});`;
const loadedWithoutScript = ":root{--font-geist-sans:var(--font-geist-sans-base)!important;--font-geist-mono:var(--font-geist-mono-base)!important}";

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="en"
      data-scroll-behavior="smooth"
      className={`${newsreader.variable} ${monaSans.variable} ${geistSans.variable} ${geistMono.variable}`}
      suppressHydrationWarning
    >
      <body className="min-h-dvh overflow-x-clip bg-background font-sans text-foreground">
        <script dangerouslySetInnerHTML={{ __html: loadedScript }} />
        <noscript>
          <style dangerouslySetInnerHTML={{ __html: loadedWithoutScript }} />
        </noscript>
        <MotionProvider>{children}</MotionProvider>
        <DownloadHelp />
      </body>
    </html>
  );
}
