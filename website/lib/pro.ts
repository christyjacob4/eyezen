import { Analytics01Icon, Award01Icon, CalendarSetting01Icon, HistoryIcon, Image01Icon } from "@hugeicons/core-free-icons";
import { site } from "@/lib/site";

/** What stays free, with no time limit. */
export const freeFeatures = [
  "Timer and breaks: Eye Care (20-20-20), Pomodoro and Deep Work",
  "The Still water break screen, with its sound",
  "Guided eye exercises",
  "Smart Pause",
  "The timer in your menu bar, with your day a click away",
  "Today's focus time, breaks and streak",
  "Your last 7 days",
];

/** What Eyezen Pro adds. The names match the app's Settings › Eyezen Pro. */
export const proFeatures = [
  {
    icon: Award01Icon,
    title: "Rings and awards",
    blurb: "Three daily rings for focus, rest and your eyes, streaks to keep, and awards to earn and share.",
    lead: "Close three rings a day, and collect awards along the way.",
    details: [
      "Focus, Rest and Eyes rings, with goals you set",
      "Streaks of days with every ring closed",
      "Awards to earn, and a new one each month",
      "Pictures of your awards to share",
    ],
  },
  {
    icon: Analytics01Icon,
    title: "Activity insights",
    blurb: "Where your time goes: apps, sites, Claude Code sessions, deep work, a timeline of your day, and CSV or JSON export.",
    lead: "See where your time goes, day by day.",
    details: [
      "Time in each app and site",
      "Claude Code sessions, by project",
      "Deep work and a timeline of your day",
      "Export to CSV or JSON",
    ],
  },
  {
    icon: Image01Icon,
    title: "Your own break screen",
    blurb: "Eleven more scenes, a new one each break, or your own photo and message.",
    lead: "Breaks that look and sound the way you want.",
    details: [
      "Twelve scenes that take turns, each with its own sound",
      "Pick the ones you like, shuffled or in order",
      "Your own photo as the backdrop",
      "Your own message on every break",
      "Your choice of sounds",
    ],
  },
  {
    icon: CalendarSetting01Icon,
    title: "Schedules and automation",
    blurb: "Your own rhythm, working hours and weekends, Focus filters and strict mode.",
    lead: "Eyezen fits around your week and runs itself.",
    details: [
      "Your own rhythm, with any focus and break lengths",
      "Working hours, and weekends off",
      "Focus filters that pause Eyezen or switch its rhythm",
      "Strict mode, for breaks you can't skip",
    ],
  },
  {
    icon: HistoryIcon,
    title: "Full history and sharing",
    blurb: "Every day you've recorded, not just this week: a print of each one in Your Year, and cards to share.",
    lead: "Your whole history, with a print of every day.",
    details: [
      "Go back to any day you've recorded",
      "Your Year: every day's print, on one calendar",
      "Months of focus in the heatmap",
      "Share a day as a day print or a Focus Card",
    ],
  },
];

export const proFaqs = [
  {
    q: "Is Eyezen Pro a subscription?",
    a: `No. Eyezen Pro is a single payment of ${site.pro.price}. There's nothing to renew.`,
  },
  {
    q: "Do I get updates?",
    a: "Yes. Every future update is included, for Pro and the rest of Eyezen, at no extra cost.",
  },
  {
    q: "How do I get my license key?",
    a: "You see it as soon as you’ve paid, and it arrives by email from Dodo Payments with your receipt. In Eyezen, open Settings › Eyezen Pro and paste the key, and Pro unlocks.",
  },
  {
    q: "Can I get a refund?",
    a: `Yes, within ${site.pro.refundDays} days of buying. Write to ${site.support} with your order details, and it goes back to the card you paid with.`,
  },
  {
    q: "What happens after the free week?",
    a: "Pro features lock until you buy Eyezen Pro, and the free app carries on: breaks, eye exercises, Smart Pause and your last 7 days. Nothing you've recorded is lost. Unlock Pro and it all comes back.",
  },
];
