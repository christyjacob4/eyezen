import { ArrowUpRight01Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { Section } from "@/components/ui/section";

type Study = {
  finding: string;
  authors: string;
  year: number;
  journal: string;
  detail?: string;
  inEyezen: string;
  href: string;
  linkLabel: string;
};

const studies: Study[] = [
  {
    finding:
      "Two weeks of 20-20-20 reminders reduced digital eye strain and dry-eye symptoms. The benefit faded a week after the reminders stopped.",
    authors: "Talens-Estarelles et al.",
    year: 2023,
    journal: "Contact Lens & Anterior Eye",
    detail: "29 participants",
    inEyezen: "Eye Care is the default mode, and it keeps reminding you.",
    href: "https://pubmed.ncbi.nlm.nih.gov/35963776/",
    linkLabel: "PubMed",
  },
  {
    finding:
      "20-second breaks on their own did not reduce symptoms during a 40-minute reading task. The authors suggest studying longer breaks.",
    authors: "Johnson & Rosenfield",
    year: 2023,
    journal: "Optometry and Vision Science",
    inEyezen: "Long breaks with stretching, water and a short walk, plus Pomodoro and Deep Work modes.",
    href: "https://doi.org/10.1097/OPX.0000000000001971",
    linkLabel: "DOI",
  },
  {
    finding:
      "A 10-second blink exercise every 20 minutes for 4 weeks improved tear-film stability from 6.5 to 8.1 seconds and cut incomplete blinks from 54% to 34%.",
    authors: "Kim et al.",
    year: 2021,
    journal: "Contact Lens & Anterior Eye",
    inEyezen: "Blink Reset is part of the regular break rotation.",
    href: "https://doi.org/10.1016/j.clae.2020.04.014",
    linkLabel: "DOI",
  },
  {
    finding: "The most effective routine they found: 15 close, squeeze, open blinks, three times a day.",
    authors: "Wolffsohn et al.",
    year: 2025,
    journal: "Contact Lens & Anterior Eye",
    inEyezen: "Blink Reset uses the same 15-blink pattern.",
    href: "https://doi.org/10.1016/j.clae.2025.102453",
    linkLabel: "DOI",
  },
  {
    finding:
      "Across 22 samples, micro-breaks of 10 minutes or less boosted vigor (d = .36) and reduced fatigue (d = .35). Longer breaks did more for performance.",
    authors: "Albulescu et al.",
    year: 2022,
    journal: "PLOS ONE",
    detail: "Meta-analysis, N = 2,335",
    inEyezen: "Short breaks for your eyes, longer ones for the rest of you.",
    href: "https://doi.org/10.1371/journal.pone.0272460",
    linkLabel: "DOI",
  },
];

export function Science() {
  return (
    <Section id="science" labelledBy="science-title" className="border-t border-border">
      <div className="grid grid-cols-1 gap-12 lg:grid-cols-[minmax(0,4fr)_minmax(0,7fr)] lg:gap-16">
        <div className="lg:sticky lg:top-28 lg:self-start">
          <h2
            id="science-title"
            className="max-w-[16ch] text-[32px] leading-[1.06] font-medium tracking-[-0.035em] text-balance sm:text-[40px] lg:text-[46px]"
          >
            What the research says
          </h2>
          <p className="mt-5 max-w-[48ch] text-[16px] leading-relaxed text-muted-foreground text-pretty">
            The evidence for screen breaks is real, but modest. Regular reminders and deliberate blinking help, mostly
            while you keep doing them. Twenty seconds on its own may not be enough, which is why Eyezen also schedules
            longer breaks.
          </p>
          <p className="mt-6 max-w-[48ch] border-l-2 border-border pl-4 text-[13.5px] leading-relaxed text-muted-foreground">
            Eyezen is a habit tool, not a medical device. If your eyes hurt or your vision changes, see an optometrist.
          </p>
        </div>

        <ol className="border-t border-border">
          {studies.map((study) => (
            <li key={study.href} className="grid grid-cols-1 gap-4 border-b border-border py-7 sm:grid-cols-[minmax(0,1fr)_minmax(0,0.62fr)] sm:gap-8">
              <div>
                <p className="text-[16px] leading-relaxed text-foreground text-pretty">{study.finding}</p>
                <p className="mt-3 flex flex-wrap items-center gap-x-3 gap-y-1 text-[13px] text-muted-foreground">
                  <span>
                    {study.authors}, {study.year}
                  </span>
                  <span className="italic">{study.journal}</span>
                  {study.detail && <span>{study.detail}</span>}
                  <a
                    href={study.href}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex items-center gap-0.5 text-primary-ink underline-offset-4 hover:underline"
                  >
                    {study.linkLabel}
                    <Icon icon={ArrowUpRight01Icon} size={13} />
                    <span className="sr-only">(opens in a new tab)</span>
                  </a>
                </p>
              </div>
              <div className="rounded-[12px] bg-surface-2 p-4 text-[13.5px] leading-relaxed sm:self-start">
                <p className="text-[12px] text-muted-foreground">In Eyezen</p>
                <p className="mt-1 text-foreground">{study.inEyezen}</p>
              </div>
            </li>
          ))}
        </ol>
      </div>
    </Section>
  );
}
