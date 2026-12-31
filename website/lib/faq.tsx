import Link from "next/link";
import { site } from "@/lib/site";

export type Question = { q: string; a: React.ReactNode };

export const questions: Question[] = [
  {
    q: "Will it interrupt my video calls?",
    a: "No. While your camera or microphone is on, Eyezen waits, and picks up again after the call. It waits for games too, and whenever you step away.",
  },
  {
    q: "Is Eyezen really free?",
    a: `Yes, for as long as you like. Eyezen Pro is optional: ${site.pro.price}, once, with every future update included. Your first week includes all of Pro, so you can see if you’d miss it.`,
  },
  {
    q: "What does it run on?",
    a: "Anything with macOS 26 Tahoe or later.",
  },
  {
    q: "How do I install it?",
    a: (
      <>
        Run <code>{site.brew}</code>, or download the DMG from the{" "}
        <a href={site.releases} target="_blank" rel="noreferrer">
          latest release
        </a>{" "}
        and drag Eyezen to Applications. Eyezen isn&apos;t notarized by Apple yet, so if you download it yourself, macOS will stop
        it the first time. Go to System Settings › Privacy &amp; Security and click Open Anyway next to Eyezen.
      </>
    ),
  },
  {
    q: "What is the 20-20-20 rule?",
    a: (
      <>
        Every 20 minutes, look at something about 20 feet (6 metres) away for 20 seconds. Eyezen keeps count for you. The{" "}
        <Link href="/research">research</Link> is worth a look too.
      </>
    ),
  },
  {
    q: "Can I skip or delay a break?",
    a: "Yes. Snooze it, up to a limit you set, or skip it. If you’d rather not have the choice, turn on strict mode.",
  },
  {
    q: "Does Eyezen send my activity anywhere?",
    a: "No. What you do all day stays on your computer. You can leave any app out, and delete your history whenever you like.",
  },
  {
    q: "How does it know about my Claude Code sessions?",
    a: (
      <>
        Claude Code keeps its own session files in <code>~/.claude</code>. Eyezen reads them there to show which project you were in and
        what you worked on. Nothing is uploaded.
      </>
    ),
  },
  {
    q: "Will it slow anything down?",
    a: "No. It’s a small native app that does almost nothing between breaks.",
  },
];
