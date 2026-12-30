import type { Metadata, Viewport } from "next";
import { Geist, Geist_Mono, Mona_Sans, Newsreader } from "next/font/google";
import { BrandLab } from "@/components/brand/brand-lab";
import { MotionProvider } from "@/components/motion-provider";
import { brandCss } from "@/lib/brand/directions";
import { brandFontVariables } from "@/lib/brand/fonts";
import { brandScript } from "@/lib/brand/script";
import { site, siteUrl } from "@/lib/site";
import "./globals.css";

/** Headlines. */
const newsreader = Newsreader({
  variable: "--font-newsreader",
  subsets: ["latin"],
  axes: ["opsz"],
  display: "swap",
});

/** Everything you read. */
const monaSans = Mona_Sans({
  variable: "--font-mona-sans",
  subsets: ["latin"],
  display: "swap",
});

// The app's own faces, for code and for the product screens.
const geistSans = Geist({
  variable: "--font-geist-sans-base",
  subsets: ["latin"],
  display: "swap",
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono-base",
  subsets: ["latin"],
  display: "swap",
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

// The site has one look, in fixed colours. Only the brand options page still follows the
// system's light or dark, and it does so before first paint.
const themeScript = `(function(){try{if(location.pathname.indexOf("/brand")!==0)return;var r=document.documentElement;var m=window.matchMedia("(prefers-color-scheme: dark)");var apply=function(d){r.classList.toggle("dark",d);r.style.colorScheme=d?"dark":"light";};var s=localStorage.getItem("theme");apply(s?s==="dark":m.matches);m.addEventListener("change",function(e){if(!localStorage.getItem("theme"))apply(e.matches);});}catch(e){}})();`;

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="en"
      data-scroll-behavior="smooth"
      className={`${newsreader.variable} ${monaSans.variable} ${geistSans.variable} ${geistMono.variable} ${brandFontVariables}`}
      suppressHydrationWarning
    >
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
        <script dangerouslySetInnerHTML={{ __html: brandScript() }} />
        <style dangerouslySetInnerHTML={{ __html: brandCss() }} />
      </head>
      <body className="min-h-dvh overflow-x-clip bg-background font-sans text-foreground">
        <MotionProvider>{children}</MotionProvider>
        <BrandLab />
      </body>
    </html>
  );
}
