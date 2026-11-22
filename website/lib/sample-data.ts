/**
 * Sample data shared by every chart replica and the Open Graph image, so the
 * Focus Card, the dashboard and the insight cards all describe the same
 * made-up Sunday. Everything here is illustrative and labelled as a sample
 * wherever it appears.
 */

export type Category =
  | "coding"
  | "writing"
  | "design"
  | "communication"
  | "meetings"
  | "browsing"
  | "entertainment"
  | "other";

/** Fixed category colors, shared with the app. Same in light and dark. */
export const categories: Record<Category, { label: string; color: string }> = {
  coding: { label: "Coding", color: "#22C55E" },
  writing: { label: "Writing", color: "#F59E0B" },
  design: { label: "Design", color: "#EC4899" },
  communication: { label: "Communication", color: "#3B82F6" },
  meetings: { label: "Meetings", color: "#8B5CF6" },
  browsing: { label: "Browsing", color: "#06B6D4" },
  entertainment: { label: "Entertainment", color: "#EF4444" },
  other: { label: "Other", color: "#94A3B8" },
};

export const categoryOrder = Object.keys(categories) as Category[];

/** A stretch of activity. Times are minutes since midnight. */
export type Segment = { start: number; end: number; category: Category; app: string };

export type DayData = {
  /** Activity segments in time order. Gaps between them are idle. */
  segments: Segment[];
  /** Completed breaks, as minutes since midnight. */
  breaks: number[];
};

/** The ribbon shows 8 AM to 8 PM: an even 12 hours, so every other label still ends on 8 PM. */
export const RIBBON_START = 8 * 60;
export const RIBBON_END = 20 * 60;

const at = (clock: string) => {
  const [h, m] = clock.split(":").map(Number);
  return h * 60 + m;
};

const seg = (start: string, end: string, category: Category, app: string): Segment => ({
  start: at(start),
  end: at(end),
  category,
  app,
});

// ---------------------------------------------------------------------------
// The sample day: Sunday, 22 November. 5h 12m of focus, 14 of 15 breaks.
// ---------------------------------------------------------------------------

export const sampleDay: DayData = {
  segments: [
    seg("9:04", "9:10", "communication", "Slack"),
    seg("9:10", "9:40", "coding", "Xcode"),
    // The longest unbroken stretch: 9:52 to 11:34, 1h 42m.
    seg("9:52", "11:18", "coding", "Xcode"),
    seg("11:18", "11:30", "browsing", "Chrome"),
    seg("11:30", "11:34", "coding", "Ghostty"),
    seg("12:00", "12:25", "meetings", "Zoom"),
    seg("13:20", "13:52", "design", "Figma"),
    seg("13:52", "13:57", "communication", "Slack"),
    seg("14:30", "14:56", "writing", "Notion"),
    seg("14:56", "15:10", "browsing", "Chrome"),
    seg("15:10", "15:34", "entertainment", "YouTube"),
    seg("16:30", "16:56", "coding", "Ghostty"),
    seg("16:56", "17:00", "other", "Finder"),
    seg("17:30", "17:48", "entertainment", "YouTube"),
  ],
  breaks: ["9:24", "9:56", "10:16", "10:36", "10:56", "11:16", "13:30", "13:50", "14:38", "14:58", "15:18", "16:36", "16:56", "17:40"].map(at),
};

export const sampleDate = { weekday: "Sunday", long: "Sunday, 22 November", us: "Sunday, November 22" };

// ---------------------------------------------------------------------------
// Derived numbers
// ---------------------------------------------------------------------------

export const focusMinutes = (day: DayData) => day.segments.reduce((sum, s) => sum + (s.end - s.start), 0);

/** Contiguous runs of activity, ignoring category changes. */
export function blocks(day: DayData) {
  const out: { start: number; end: number }[] = [];
  for (const s of day.segments) {
    const last = out.at(-1);
    if (last && last.end === s.start) last.end = s.end;
    else out.push({ start: s.start, end: s.end });
  }
  return out;
}

export function longestBlock(day: DayData) {
  return blocks(day).reduce((best, b) => (b.end - b.start > best.end - best.start ? b : best), { start: 0, end: 0 });
}

/** Minutes of activity in each hour of the ribbon window. */
export function minutesPerHour(day: DayData, from = RIBBON_START, to = RIBBON_END) {
  const hours: { hour: number; minutes: number }[] = [];
  for (let h = from; h < to; h += 60) {
    const minutes = day.segments.reduce(
      (sum, s) => sum + Math.max(0, Math.min(s.end, h + 60) - Math.max(s.start, h)),
      0,
    );
    hours.push({ hour: h / 60, minutes });
  }
  return hours;
}

export function minutesByApp(day: DayData) {
  const totals = new Map<string, { app: string; category: Category; minutes: number }>();
  for (const s of day.segments) {
    // YouTube is a site, so it counts toward the browser it played in.
    const app = s.app === "YouTube" ? "Chrome" : s.app;
    const category = s.app === "YouTube" ? "browsing" : s.category;
    const entry = totals.get(app) ?? { app, category, minutes: 0 };
    entry.minutes += s.end - s.start;
    totals.set(app, entry);
  }
  return [...totals.values()].sort((a, b) => b.minutes - a.minutes);
}

export function minutesByCategory(day: DayData) {
  const totals = new Map<Category, number>();
  for (const s of day.segments) totals.set(s.category, (totals.get(s.category) ?? 0) + s.end - s.start);
  return categoryOrder.filter((c) => totals.has(c)).map((c) => ({ category: c, minutes: totals.get(c)! }));
}

/** 312 -> "5h 12m", 42 -> "42m" */
export function formatMinutes(total: number) {
  const h = Math.floor(total / 60);
  const m = total % 60;
  if (h === 0) return `${m}m`;
  return m === 0 ? `${h}h` : `${h}h ${m}m`;
}

/** 610 -> "10:10" */
export function formatClock24(minutes: number) {
  return `${Math.floor(minutes / 60)}:${String(minutes % 60).padStart(2, "0")}`;
}

/** 13 -> "1 PM", 12 -> "12 PM" */
export function formatHour(hour: number, withPeriod = true) {
  const h12 = ((hour + 11) % 12) + 1;
  if (!withPeriod) return String(h12);
  return `${h12} ${hour < 12 || hour === 24 ? "AM" : "PM"}`;
}

const dayTotal = focusMinutes(sampleDay);
const longest = longestBlock(sampleDay);
const peak = minutesPerHour(sampleDay).reduce((best, h) => (h.minutes > best.minutes ? h : best));

/** Headline numbers for the sample day. */
export const dayStats = {
  focus: dayTotal, // 312
  breaksTaken: sampleDay.breaks.length, // 14
  breaksDue: 15,
  /** Seconds rested vs. seconds due: 14 breaks, one cut 4 s short, out of 15. */
  eyesRested: Math.round(((14 * 20 - 4) / (15 * 20)) * 100), // 92
  streakDays: 6,
  longest: longest.end - longest.start, // 102
  longestFrom: longest.start,
  peakHour: peak.hour, // 10
  /** Share of focus spent in single-activity runs of 25 minutes or more. */
  deepWork: Math.round(
    (sampleDay.segments
      .filter((s) => s.end - s.start >= 25 && !["meetings", "entertainment"].includes(s.category))
      .reduce((sum, s) => sum + s.end - s.start, 0) /
      dayTotal) *
      100,
  ), // 64
  topDistraction: { name: "YouTube", minutes: 42 },
  screenTime: 6 * 60 + 26,
  firstActive: sampleDay.segments[0].start,
};

export const peakLabel = `${formatHour(dayStats.peakHour, false)}–${formatHour(dayStats.peakHour + 1)}`; // "10–11 AM"

export const topApps = minutesByApp(sampleDay);

export const topSites = [
  { domain: "youtube.com", minutes: 42 },
  { domain: "github.com", minutes: 14 },
  { domain: "developer.apple.com", minutes: 12 },
];

export const claudeSessions = [
  { project: "eyezen", title: "Add a rhythm ribbon to the dashboard", minutes: 72 },
  { project: "website", title: "Build the Focus Card share image", minutes: 41 },
  { project: "dotfiles", title: "Speed up zsh startup", minutes: 17 },
];

export const claudeTotal = claudeSessions.reduce((sum, s) => sum + s.minutes, 0); // 130

// ---------------------------------------------------------------------------
// The sample week: Monday 16 to Sunday 22 November
// ---------------------------------------------------------------------------

/** Small deterministic PRNG so server and client render the same "random" data. */
function mulberry32(seed: number) {
  let a = seed;
  return () => {
    a |= 0;
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const pick = <T,>(rand: () => number, items: readonly (readonly [T, number])[]) => {
  const total = items.reduce((sum, [, w]) => sum + w, 0);
  let r = rand() * total;
  for (const [item, w] of items) {
    r -= w;
    if (r <= 0) return item;
  }
  return items[items.length - 1][0];
};

const weightedCategories = [
  ["coding", 9],
  ["writing", 2],
  ["design", 2],
  ["communication", 1.6],
  ["meetings", 1.2],
  ["browsing", 1.6],
  ["entertainment", 0.5],
  ["other", 0.3],
] as const;

// The first thing in a morning is usually messages, not a video.
const morningCategories = [
  ["communication", 3],
  ["coding", 4],
  ["writing", 1],
] as const;

const appFor: Record<Category, string> = {
  coding: "Xcode",
  writing: "Notion",
  design: "Figma",
  communication: "Slack",
  meetings: "Zoom",
  browsing: "Chrome",
  entertainment: "YouTube",
  other: "Finder",
};

/** Builds a plausible day with exactly `total` minutes of activity. */
function generateDay(total: number, seed: number): DayData {
  if (total === 0) return { segments: [], breaks: [] };
  const rand = mulberry32(seed);
  const count = Math.max(1, Math.min(7, Math.round(total / 52)));
  const weights = Array.from({ length: count }, () => 0.6 + rand());
  const weightSum = weights.reduce((a, b) => a + b, 0);
  const lengths = weights.map((w) => Math.max(8, Math.floor((w / weightSum) * total)));
  lengths[lengths.length - 1] += total - lengths.reduce((a, b) => a + b, 0);

  const segments: Segment[] = [];
  let cursor = 8 * 60 + 40 + Math.floor(rand() * 40);
  let lunched = false;
  for (const length of lengths) {
    let left = length;
    let start = cursor;
    while (left > 0) {
      const piece = left < 22 ? left : Math.min(left, 12 + Math.floor(rand() * 56));
      const category = pick(rand, segments.length === 0 ? morningCategories : weightedCategories);
      segments.push({ start, end: start + piece, category, app: appFor[category] });
      start += piece;
      left -= piece;
    }
    cursor = start + 8 + Math.floor(rand() * 34);
    if (!lunched && cursor > 12 * 60) {
      cursor += 40;
      lunched = true;
    }
  }

  // Merge neighbours that ended up in the same category.
  const merged: Segment[] = [];
  for (const s of segments) {
    const last = merged.at(-1);
    if (last && last.end === s.start && last.category === s.category) last.end = s.end;
    else merged.push({ ...s });
  }

  // Squeeze into the ribbon window if the gaps pushed the day past the end of the ribbon.
  const overflow = merged.at(-1)!.end - (RIBBON_END - 10);
  if (overflow > 0) {
    const shift = Math.min(overflow, merged[0].start - RIBBON_START - 10);
    for (const s of merged) {
      s.start -= shift;
      s.end -= shift;
    }
  }

  // A break every 20 minutes of activity; roughly one in eight gets skipped.
  const breaks: number[] = [];
  let worked = 0;
  for (const s of merged) {
    for (let t = s.start; t < s.end; t++) {
      worked++;
      if (worked % 20 === 0 && rand() > 0.12) breaks.push(t);
    }
  }
  return { segments: merged, breaks };
}

const weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] as const;
const weekdaysLong = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"] as const;

/** Focus minutes per day, Monday first. */
const thisWeekTotals = [0, 276, 364, 328, 290, 106, 312];
const lastWeekTotals = [300, 262, 318, 240, 210, 0, 90];

export const sampleWeek = thisWeekTotals.map((total, i) => ({
  day: weekdays[i],
  dayLong: weekdaysLong[i],
  date: 16 + i,
  data: i === 6 ? sampleDay : generateDay(total, 7 + i * 31),
}));

const weekTotal = thisWeekTotals.reduce((a, b) => a + b, 0);
const lastWeekTotal = lastWeekTotals.reduce((a, b) => a + b, 0);
const bestDayIndex = thisWeekTotals.indexOf(Math.max(...thisWeekTotals));
const weekBreaks = sampleWeek.reduce((sum, d) => sum + d.data.breaks.length, 0);
const weekDue = thisWeekTotals.reduce((sum, t) => sum + Math.floor(t / 20), 0);
const weekLongest = sampleWeek.reduce((best, d) => {
  const b = longestBlock(d.data);
  return Math.max(best, b.end - b.start);
}, 0);

export const weekStats = {
  focus: weekTotal,
  lastWeek: lastWeekTotal,
  delta: Math.round(((weekTotal - lastWeekTotal) / lastWeekTotal) * 100), // +18
  breaksTaken: weekBreaks,
  eyesRested: Math.round((weekBreaks / weekDue) * 100),
  streakDays: dayStats.streakDays,
  bestDay: weekdaysLong[bestDayIndex],
  bestDayMinutes: thisWeekTotals[bestDayIndex],
  longest: weekLongest,
  thisWeek: thisWeekTotals,
  lastWeekDays: lastWeekTotals,
  range: "16–22 November",
};

// ---------------------------------------------------------------------------
// 26 weeks of focus for the heatmap, ending on the sample Sunday
// ---------------------------------------------------------------------------

export const HEATMAP_WEEKS = 26;

/** Level 0 to 4: none, under 1 h, 1–3 h, 3–5 h, 5 h and more. */
export function heatLevel(minutes: number) {
  if (minutes <= 0) return 0;
  if (minutes < 60) return 1;
  if (minutes < 180) return 2;
  if (minutes < 300) return 3;
  return 4;
}

const monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

function buildHeatmap() {
  const rand = mulberry32(2026);
  const end = Date.UTC(2026, 10, 22); // Sunday, 22 November 2026
  const days = HEATMAP_WEEKS * 7;
  const start = end - (days - 1) * 86_400_000; // a Monday
  const known = [...lastWeekTotals, ...thisWeekTotals];

  const cells = Array.from({ length: days }, (_, i) => {
    const date = new Date(start + i * 86_400_000);
    const weekday = i % 7; // 0 = Monday
    let minutes: number;
    if (i >= days - known.length) {
      minutes = known[i - (days - known.length)];
    } else if (date.getUTCMonth() === 7 && date.getUTCDate() >= 10 && date.getUTCDate() <= 16) {
      minutes = 0; // a week off in August
    } else if (weekday >= 5) {
      minutes = rand() < 0.55 ? 0 : Math.round(20 + rand() * 150);
    } else {
      const r = rand();
      minutes = r < 0.07 ? 0 : r < 0.2 ? Math.round(25 + rand() * 80) : Math.round(130 + rand() * 260);
    }
    return {
      col: Math.floor(i / 7),
      row: weekday,
      minutes,
      level: heatLevel(minutes),
      label: `${weekdaysLong[weekday]}, ${date.getUTCDate()} ${monthNames[date.getUTCMonth()]}`,
      month: date.getUTCMonth(),
    };
  });

  // Month labels sit over the first full week of each month; skip any that would collide.
  const months: { col: number; label: string }[] = [];
  for (let col = 0; col < HEATMAP_WEEKS; col++) {
    const first = cells[col * 7];
    const prev = col > 0 ? cells[(col - 1) * 7] : null;
    if (!prev || prev.month !== first.month) {
      const lastLabel = months.at(-1);
      if (col === 0 && cells[7].month !== first.month) continue;
      if (!lastLabel || col - lastLabel.col >= 3) months.push({ col, label: monthNames[first.month] });
    }
  }

  const total = cells.reduce((sum, c) => sum + c.minutes, 0);
  const activeDays = cells.filter((c) => c.minutes > 0).length;
  const byWeekday = weekdaysLong.map((day, row) => {
    const days = cells.filter((c) => c.row === row);
    return { day, average: Math.round(days.reduce((sum, c) => sum + c.minutes, 0) / days.length) };
  });
  const bestWeekday = byWeekday.reduce((best, d) => (d.average > best.average ? d : best));
  return { cells, months, totalHours: Math.round(total / 60), activeDays, byWeekday, bestWeekday };
}

export const heatmap = buildHeatmap();
