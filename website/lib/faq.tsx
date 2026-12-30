import Link from "next/link";
import { site } from "@/lib/site";

export type Question = { q: string; a: React.ReactNode };

export const questions: Question[] = [
  {
    q: "Will it interrupt my video calls?",
    a: "No. While your camera or microphone is in use, Eyezen pauses and picks up again after the call. It also pauses while you play a game, when you're idle, or when your screen locks or sleeps. And with Focus filters, any macOS Focus can pause it or switch its rhythm.",
  },
  {
    q: "Is Eyezen really free?",
    a: `Yes. Eyezen is free to use, with no account and no time limit. Eyezen Pro is optional: ${site.pro.price}, once, with every future update included. Every download comes with a free week of Pro, so you can try all of it first.`,
  },
  {
    q: "Which Macs does it run on?",
    a: "Any Mac running macOS 26 Tahoe or later. Eyezen is a native SwiftUI app written in Swift 6 and designed around Liquid Glass.",
  },
  {
    q: "How do I install it?",
    a: (
      <>
        Run <code>{site.brew}</code>, or download the DMG from the{" "}
        <a href={site.releases} target="_blank" rel="noreferrer">
          latest release
        </a>{" "}
        and drag Eyezen to Applications. Builds aren&apos;t notarized yet, so the first time you open it, go to System Settings ›
        Privacy &amp; Security and click Open Anyway next to Eyezen.
      </>
    ),
  },
  {
    q: "What is the 20-20-20 rule?",
    a: (
      <>
        Every 20 minutes, look at something about 20 feet (6 m) away for 20 seconds. It&apos;s Eyezen&apos;s default Eye Care mode. The{" "}
        <Link href="/research">research page</Link> covers what it can and can&apos;t do on its own.
      </>
    ),
  },
  {
    q: "Can I skip or delay a break?",
    a: "Yes. You can snooze a break, up to a limit you set for each cycle, or skip it. If you'd rather not have the option, turn on strict mode.",
  },
  {
    q: "Does Eyezen send my activity anywhere?",
    a: "No. There's no account and no telemetry, and your activity is stored locally with SwiftData. Eyezen only goes online to check an Eyezen Pro license key, and to fetch a site's icon from that site. With Pro, you can export your activity as CSV or JSON whenever you want.",
  },
  {
    q: "How does it know about my Claude Code sessions?",
    a: (
      <>
        It reads the session files Claude Code already keeps in <code>~/.claude</code> on your Mac, to show which project you were in
        and what each session was about. Nothing is uploaded.
      </>
    ),
  },
  {
    q: "Will it slow down my Mac?",
    a: "Eyezen is event-driven, so it does almost nothing between timers. It's built to run all day with very low CPU use.",
  },
];
