/**
 * The production URL, for canonical and Open Graph links. Deploys set it from
 * the SITE_URL repository variable (.github/workflows/website.yml).
 */
export const siteUrl = process.env.NEXT_PUBLIC_SITE_URL || "http://localhost:3000";

/** Dodo Payments' test-mode checkout for Eyezen Pro. Only `next dev` falls back to it. */
const testCheckout = "https://test.checkout.dodopayments.com/buy/pdt_0NssSQLkspXFLT8ObHTGv?quantity=1";

const checkout = process.env.NEXT_PUBLIC_EYEZEN_CHECKOUT_URL || (process.env.NODE_ENV !== "production" ? testCheckout : undefined);
/** The checkout, told to come back to /thanks, where people see their key straight away. */
const checkoutAndBack = checkout && `${checkout}${checkout.includes("?") ? "&" : "?"}redirect_url=${encodeURIComponent(`${siteUrl}/thanks`)}`;

export const site = {
  name: "Eyezen",
  tagline: "Focus deeply. Rest your eyes.",
  description:
    "Eyezen is a menu bar app for macOS 26 that reminds you to look away with the 20-20-20 rule, guides short eye exercises during breaks, and shows where your time went, all on your Mac. Free to use, with Eyezen Pro for $25 once.",
  // Downloads and bug reports live in a public repo; the source repo is private.
  releases: "https://github.com/christyjacob4/eyezen-releases/releases",
  issues: "https://github.com/christyjacob4/eyezen-releases/issues",
  dmg: "https://github.com/christyjacob4/eyezen-releases/releases/latest/download/Eyezen.dmg",
  brew: "brew install --cask christyjacob4/eyezen/eyezen",
  requirement: "macOS 26 or later",
  support: "support@eyezen.dev",
  pro: {
    price: "$25",
    trialDays: 7,
    refundDays: 7,
    /**
     * Where "Buy Eyezen Pro" goes, fixed at build time by NEXT_PUBLIC_EYEZEN_CHECKOUT_URL.
     * Without it, `next dev` uses the test checkout and a production build has none, so
     * the buy buttons read "Available soon" instead of selling in test mode.
     */
    checkout: checkoutAndBack,
  },
} as const;

export const navLinks = [
  { href: "/#tour", label: "Features" },
  { href: "/research", label: "Research" },
  { href: "/#pricing", label: "Pricing" },
  { href: "/#faq", label: "FAQ" },
] as const;
