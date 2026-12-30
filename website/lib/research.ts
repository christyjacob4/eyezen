export type Study = {
  finding: string;
  authors: string;
  year: number;
  journal: string;
  detail?: string;
  /** What Eyezen does about it. */
  inEyezen: string;
  href: string;
  linkLabel: string;
};

export const studies: Study[] = [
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
