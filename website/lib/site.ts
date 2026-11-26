/**
 * The production URL, for canonical and Open Graph links. Deploys set it from
 * the SITE_URL repository variable (.github/workflows/website.yml).
 */
export const siteUrl = process.env.NEXT_PUBLIC_SITE_URL || "http://localhost:3000";

export const site = {
  name: "Eyezen",
  tagline: "Focus deeply. Rest your eyes.",
  description:
    "Eyezen is a free menu bar app for macOS 26. It reminds you to look away with the 20-20-20 rule, guides short eye exercises during breaks, and shows where your time went, all on your Mac.",
  repo: "https://github.com/christyjacob4/eyezen",
  releases: "https://github.com/christyjacob4/eyezen/releases",
  issues: "https://github.com/christyjacob4/eyezen/issues",
  license: "https://github.com/christyjacob4/eyezen/blob/main/LICENSE",
  dmg: "https://github.com/christyjacob4/eyezen/releases/latest/download/Eyezen.dmg",
  brew: "brew install --cask christyjacob4/eyezen/eyezen",
  requirement: "macOS 26 or later",
} as const;

export const navLinks = [
  { href: "#features", label: "Features" },
  { href: "#exercises", label: "Exercises" },
  { href: "#insights", label: "Insights" },
  { href: "#science", label: "Science" },
  { href: "#faq", label: "FAQ" },
] as const;
