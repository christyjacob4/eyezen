export type Study = {
  finding: string;
  authors: string;
  year: number;
  journal: string;
  detail?: string;
  /** The study's most telling number, and what it's a number of. */
  number: string;
  label: string;
  href: string;
  linkLabel: string;
};

/** The studies closest to what Eyezen does. Every number is from the study's own abstract. */
export const studies: Study[] = [
  {
    number: "2 weeks",
    label: "of reminders to ease tired eyes",
    finding: "Two weeks of 20-20-20 reminders reduced digital eye strain and dry eye symptoms.",
    authors: "Talens-Estarelles et al.",
    year: 2023,
    journal: "Contact Lens & Anterior Eye",
    detail: "29 participants",
    href: "https://pubmed.ncbi.nlm.nih.gov/35963776/",
    linkLabel: "PubMed",
  },
  {
    number: "63 studies",
    label: "on tired eyes, brought together",
    finding: "People who take regular breaks have far lower odds of eye strain.",
    authors: "Song et al.",
    year: 2026,
    journal: "Journal of Global Health",
    detail: "Meta-analysis",
    href: "https://doi.org/10.7189/jogh.16.04053",
    linkLabel: "DOI",
  },
  {
    number: "15 blinks",
    label: "three times a day",
    finding: "Close, squeeze, open: 15 blinks at a time was the best routine they tested for dry eyes.",
    authors: "Wolffsohn et al.",
    year: 2025,
    journal: "Contact Lens & Anterior Eye",
    detail: "126 participants with dry eye",
    href: "https://doi.org/10.1016/j.clae.2025.102453",
    linkLabel: "DOI",
  },
  {
    number: "17%, not 44%",
    label: "had new neck pain after six months",
    finding: "Office workers who took active breaks were much less likely to develop neck pain or lower back pain.",
    authors: "Waongenngarm et al.",
    year: 2021,
    journal: "Scandinavian Journal of Work, Environment & Health",
    detail: "Randomised trial, 193 participants",
    href: "https://doi.org/10.5271/sjweh.3949",
    linkLabel: "DOI",
  },
  {
    number: "10 minutes",
    label: "or less is all it takes",
    finding: "Short breaks between tasks left people with more energy and less fatigue.",
    authors: "Albulescu et al.",
    year: 2022,
    journal: "PLOS ONE",
    detail: "Meta-analysis, 2,335 participants",
    href: "https://doi.org/10.1371/journal.pone.0272460",
    linkLabel: "DOI",
  },
];
