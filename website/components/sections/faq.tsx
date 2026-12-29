import { Accordion, AccordionContent, AccordionItem, AccordionTrigger } from "@/components/ui/accordion";
import { Section } from "@/components/ui/section";
import { site } from "@/lib/site";

export type FAQItem = { q: string; a: React.ReactNode };

const faqs: FAQItem[] = [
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
        Run <code className="rounded-[5px] bg-surface-2 px-1.5 py-0.5 font-mono text-[13px] text-foreground">{site.brew}</code>, or
        download the DMG from the{" "}
        <a href={site.releases} className="text-primary-ink underline underline-offset-4" target="_blank" rel="noreferrer">
          latest release
        </a>{" "}
        and drag Eyezen to Applications. Builds aren&apos;t notarized yet, so the first time you open it, go to System
        Settings › Privacy &amp; Security and click Open Anyway next to Eyezen.
      </>
    ),
  },
  {
    q: "What is the 20-20-20 rule?",
    a: "Every 20 minutes, look at something about 20 feet (6 m) away for 20 seconds. It's Eyezen's default Eye Care mode. The research section above covers what it can and can't do on its own.",
  },
  {
    q: "Does Eyezen send my activity anywhere?",
    a: "No. There's no account and no telemetry, and your activity is stored locally with SwiftData. Eyezen only goes online to check an Eyezen Pro license key, and to fetch a site's icon from that site. With Pro, you can export your activity as CSV or JSON whenever you want.",
  },
  {
    q: "How does it know about my Claude Code sessions?",
    a: "It reads the session files Claude Code already keeps in ~/.claude on your Mac, to show which project you were in and what each session was about. Nothing is uploaded.",
  },
  {
    q: "Will it interrupt my video calls?",
    a: "No. While your camera or microphone is in use, Eyezen pauses and picks up again after the call. It also pauses while you play a game, when you're idle, or when your screen locks or sleeps. And with Focus filters, any macOS Focus can pause it or switch its rhythm.",
  },
  {
    q: "Can I skip or delay a break?",
    a: "Yes. You can snooze a break, up to a limit you set for each cycle, or skip it. If you'd rather not have the option, turn on strict mode.",
  },
  {
    q: "Will it slow down my Mac?",
    a: "Eyezen is event-driven, so it does almost nothing between timers. It's built to run all day with very low CPU use.",
  },
];

/** The questions section. The homepage uses the general questions; /pro passes its own. */
export function FAQ({ items = faqs }: { items?: FAQItem[] }) {
  return (
    <Section id="faq" labelledBy="faq-title" className="border-t border-border">
      <div className="grid grid-cols-1 gap-10 lg:grid-cols-[minmax(0,4fr)_minmax(0,7fr)] lg:gap-16">
        <div className="lg:sticky lg:top-28 lg:self-start">
          <h2
            id="faq-title"
            className="text-[32px] leading-[1.06] font-medium tracking-[-0.035em] sm:text-[40px] lg:text-[46px]"
          >
            Questions
          </h2>
          <p className="mt-5 max-w-[40ch] text-[16px] leading-relaxed text-muted-foreground">
            Something missing?{" "}
            <a href={site.issues} target="_blank" rel="noreferrer" className="text-primary-ink underline underline-offset-4">
              Open an issue on GitHub
            </a>
            .
          </p>
        </div>
        <Accordion type="single" collapsible className="border-t border-border">
          {items.map((item) => (
            <AccordionItem key={item.q} value={item.q}>
              <AccordionTrigger>{item.q}</AccordionTrigger>
              <AccordionContent>{item.a}</AccordionContent>
            </AccordionItem>
          ))}
        </Accordion>
      </div>
    </Section>
  );
}
