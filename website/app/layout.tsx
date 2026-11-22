import type { Metadata, Viewport } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import { MotionProvider } from "@/components/motion-provider";
import { site } from "@/lib/site";
import "./globals.css";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
  display: "swap",
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
  display: "swap",
});

const siteUrl =
  process.env.NEXT_PUBLIC_SITE_URL ??
  (process.env.VERCEL_PROJECT_PRODUCTION_URL
    ? `https://${process.env.VERCEL_PROJECT_PRODUCTION_URL}`
    : "http://localhost:3000");

const title = "Eyezen: focus deeply, rest your eyes";

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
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
    "open source",
  ],
  authors: [{ name: "Eyezen contributors", url: site.repo }],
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
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#fafaf9" },
    { media: "(prefers-color-scheme: dark)", color: "#0e0d0c" },
  ],
};

// Runs before first paint so the page never flashes the wrong theme.
// It also follows system changes until the visitor picks a theme with the toggle.
const themeScript = `(function(){try{var r=document.documentElement;var m=window.matchMedia("(prefers-color-scheme: dark)");var apply=function(d){r.classList.toggle("dark",d);r.style.colorScheme=d?"dark":"light";};var s=localStorage.getItem("theme");apply(s?s==="dark":m.matches);m.addEventListener("change",function(e){if(!localStorage.getItem("theme"))apply(e.matches);});}catch(e){}})();`;

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="en"
      className={`${geistSans.variable} ${geistMono.variable}`}
      suppressHydrationWarning
    >
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
      </head>
      <body className="min-h-dvh overflow-x-clip bg-background font-sans text-foreground">
        <MotionProvider>{children}</MotionProvider>
      </body>
    </html>
  );
}
