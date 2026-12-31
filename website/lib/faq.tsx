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
    q: "Is it available on Windows and Linux?",
    a: "Not yet, but both are coming soon. For now, Eyezen needs macOS 26 or later.",
  },
  {
    q: "What is the 20-20-20 rule?",
    a: (
      <>
        Every 20 minutes, look at something about 20 feet (6 metres) away for 20 seconds. Eyezen gives you 30, and 5 minutes every
        hour to get up and move. The <Link href="/research">research</Link> is worth a look too.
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
];
