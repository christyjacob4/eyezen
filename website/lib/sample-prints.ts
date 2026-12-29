/**
 * Day prints for the sample year: the hours run across from 5 AM, the day's
 * top apps run down, and each cell holds the minutes that app had in that
 * hour. The sample Sunday is the same day every other replica shows; the
 * rest of the year is made up, deterministically, so server and client agree.
 */

import { type Category, type DayData, type Segment, categories, sampleDay } from "./sample-data";

/** A print runs from 5 AM to 5 AM the next morning, so a late night stays on its day. */
export const PRINT_START = 5 * 60;
export const PRINT_HOURS = 24;
/** A day with less activity than this isn't collected. */
const COLLECTED_MINUTES = 5;

export type PrintApp = { app: string; category: Category; minutes: number[]; total: number };

export type DayPrint = {
  /** Minutes active in each hour, and what had the most of it. */
  minutes: number[];
  categories: (Category | null)[];
  /** The top five apps, most time first. */
  apps: PrintApp[];
  /** Breaks taken in each hour. */
  breaks: number[];
  active: number;
  longestFocus: number;
  breakCount: number;
  ringsClosed: number;
  topCategory: Category | null;
};

/** How bright a cell is, from 0 (nothing) to 4 (most of the hour). */
export function printLevel(minutes: number) {
  if (minutes < 0.5) return 0;
  if (minutes < 15) return 1;
  if (minutes < 30) return 2;
  if (minutes < 45) return 3;
  return 4;
}

/** The opacity of each level's colour. */
export const printStrength = [0, 0.3, 0.5, 0.72, 1];

/** "6a", "12p": the hour of the clock a column shows, for every third column. */
export function printAxisLabel(column: number) {
  const hour = (5 + column) % 24;
  if (hour % 3 !== 0) return "";
  const h12 = ((hour + 11) % 12) + 1;
  return `${h12}${hour < 12 ? "a" : "p"}`;
}

/** "9–10 AM" for a column. */
export function printHourName(column: number) {
  const hour = (5 + column) % 24;
  const fmt = (h: number) => `${((h + 11) % 12) + 1} ${h % 24 < 12 ? "AM" : "PM"}`;
  return `${fmt(hour)} – ${fmt(hour + 1)}`;
}

const focusCategories = new Set<Category>(["coding", "writing", "design", "browsing"]);

export function makePrint(day: DayData, ringsClosed: number): DayPrint {
  const empty = () => Array.from({ length: PRINT_HOURS }, () => 0);
  const minutes = empty();
  const byCategory = Array.from({ length: PRINT_HOURS }, () => new Map<Category, number>());
  const byApp = new Map<string, PrintApp>();
  const totals = new Map<Category, number>();
  const end = PRINT_START + PRINT_HOURS * 60;

  for (const s of day.segments) {
    // A site counts toward the browser it played in, as on the Today page.
    const app = s.app === "YouTube" ? "Chrome" : s.app;
    const category = s.app === "YouTube" ? "browsing" : s.category;
    const entry = byApp.get(app) ?? { app, category, minutes: empty(), total: 0 };
    let cursor = Math.max(s.start, PRINT_START);
    const stop = Math.min(s.end, end);
    while (cursor < stop) {
      const column = Math.floor((cursor - PRINT_START) / 60);
      const sliceEnd = Math.min(stop, PRINT_START + (column + 1) * 60);
      const slice = sliceEnd - cursor;
      minutes[column] += slice;
      byCategory[column].set(s.category, (byCategory[column].get(s.category) ?? 0) + slice);
      entry.minutes[column] += slice;
      entry.total += slice;
      totals.set(s.category, (totals.get(s.category) ?? 0) + slice);
      cursor = sliceEnd;
    }
    byApp.set(app, entry);
  }

  const breaks = empty();
  for (const time of day.breaks) {
    if (time >= PRINT_START && time < end) breaks[Math.floor((time - PRINT_START) / 60)] += 1;
  }

  // Focused work joins across gaps of two minutes or less, and ends at anything else.
  let longestFocus = 0;
  let run = 0;
  let lastEnd: number | null = null;
  for (const s of day.segments) {
    if (focusCategories.has(s.category)) {
      if (lastEnd === null || s.start - lastEnd > 2) run = 0;
      run += s.end - s.start;
      lastEnd = s.end;
      longestFocus = Math.max(longestFocus, run);
    } else {
      run = 0;
      lastEnd = null;
    }
  }

  const strongest = (map: Map<Category, number>) =>
    [...map.entries()].filter(([, m]) => m >= 0.5).sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))[0]?.[0] ?? null;

  return {
    minutes,
    categories: byCategory.map(strongest),
    apps: [...byApp.values()].sort((a, b) => b.total - a.total || a.app.localeCompare(b.app)).slice(0, 5),
    breaks,
    active: minutes.reduce((a, b) => a + b, 0),
    longestFocus,
    breakCount: breaks.reduce((a, b) => a + b, 0),
    ringsClosed,
    topCategory: strongest(totals),
  };
}

// ---------------------------------------------------------------------------
// The sample year, 2026, collected up to the sample Sunday
// ---------------------------------------------------------------------------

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

const apps: Record<Category, string[]> = {
  coding: ["Xcode", "Ghostty", "Zed"],
  writing: ["Notion", "Pages"],
  design: ["Figma", "Sketch"],
  communication: ["Slack", "Mail"],
  meetings: ["Zoom", "FaceTime"],
  browsing: ["Chrome", "Safari"],
  entertainment: ["Music", "TV"],
  other: ["Finder"],
};

type Shape = { start: number; end: number; block: [number, number]; breakEvery: number; mix: Partial<Record<Category, number>> };

/** The kinds of day the sample year is made of. Times are minutes since midnight. */
const shapes: Record<string, Shape> = {
  deep: { start: 510, end: 1140, block: [28, 110], breakEvery: 48, mix: { coding: 58, browsing: 15, communication: 10, writing: 9, entertainment: 8 } },
  meetings: { start: 540, end: 1080, block: [6, 35], breakEvery: 75, mix: { meetings: 35, communication: 30, writing: 15, browsing: 20 } },
  design: { start: 600, end: 1200, block: [15, 60], breakEvery: 55, mix: { design: 50, browsing: 20, communication: 15, entertainment: 15 } },
  night: { start: 840, end: 1530, block: [10, 80], breakEvery: 90, mix: { coding: 45, entertainment: 25, communication: 15, browsing: 15 } },
  writing: { start: 420, end: 750, block: [25, 90], breakEvery: 50, mix: { writing: 60, browsing: 25, entertainment: 15 } },
  scattered: { start: 480, end: 1320, block: [3, 20], breakEvery: 140, mix: { communication: 25, browsing: 25, entertainment: 15, coding: 15, meetings: 10, other: 10 } },
};

/** What each weekday usually is, Monday first: scattered Mondays, deep Tuesdays, meeting Wednesdays… */
const usual = ["scattered", "deep", "meetings", "design", "night", "writing", "writing"];

function pick(rand: () => number, weights: Partial<Record<Category, number>>): Category {
  const entries = Object.entries(weights) as [Category, number][];
  let x = rand() * entries.reduce((sum, [, w]) => sum + w, 0);
  for (const [category, w] of entries) {
    x -= w;
    if (x <= 0) return category;
  }
  return entries[entries.length - 1][0];
}

function makeDay(shape: Shape, rand: () => number): DayData {
  const start = shape.start + Math.round((rand() - 0.5) * 90);
  const end = shape.end + Math.round((rand() - 0.5) * 120);
  const mix = Object.fromEntries(Object.entries(shape.mix).map(([k, w]) => [k, (w ?? 0) * (0.6 + rand() * 0.8)]));
  const segments: Segment[] = [];
  const breaks: number[] = [];
  let t = start;
  let last: Category | null = null;
  let since = 0;
  let lunch = false;
  let nextBreak = shape.breakEvery * (0.8 + rand() * 0.4);
  while (t < end - 5) {
    if (!lunch && t >= 750 && t < 840 && end > 900) {
      lunch = true;
      t += Math.round(35 + rand() * 25);
      continue;
    }
    const category: Category = last && rand() < 0.3 ? last : pick(rand, mix);
    const e = Math.min(end, Math.round(t + shape.block[0] + rand() * (shape.block[1] - shape.block[0])));
    const options = apps[category];
    const roll = rand();
    const app = options[roll < 0.6 || options.length === 1 ? 0 : 1 + Math.floor(rand() * (options.length - 1))];
    segments.push({ start: t, end: e, category, app });
    since += e - t;
    t = e;
    last = category;
    if (since >= nextBreak) {
      breaks.push(t);
      t += 1;
      since = 0;
      nextBreak = shape.breakEvery * (0.8 + rand() * 0.4);
    } else if (rand() < 0.22) {
      t += Math.round(4 + rand() * 16);
    }
  }
  return { segments, breaks };
}

const DAY = 86_400_000;
const monthsShort = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
const monthsLong = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
const weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"];

export type YearDay = {
  index: number;
  /** "Sunday, 22 November" */
  label: string;
  weekday: number;
  column: number;
  future: boolean;
  print: DayPrint | null;
  /** Which day of the collection this is, counting from the first. */
  number: number | null;
};

function buildYear() {
  const first = Date.UTC(2026, 0, 1); // a Thursday
  const lead = 3; // Monday, Tuesday and Wednesday come before it in the first week
  const sample = Math.round((Date.UTC(2026, 10, 22) - first) / DAY); // Sunday, 22 November
  const days: YearDay[] = [];
  const months: { column: number; label: string }[] = [];
  let collected = 0;
  let streak = 0;
  let longestStreak = 0;
  let active = 0;
  const appTotals = new Map<string, { app: string; category: Category; total: number; weeks: number[] }>();
  const columns = Math.ceil((365 + lead) / 7);
  const rhythm = Array.from({ length: 7 }, () => Array.from({ length: PRINT_HOURS }, () => 0));

  for (let index = 0; index < 365; index++) {
    const date = new Date(first + index * DAY);
    const weekday = (date.getUTCDay() + 6) % 7;
    const column = Math.floor((index + lead) / 7);
    if (date.getUTCDate() === 1) months.push({ column, label: monthsShort[date.getUTCMonth()] });
    const label = `${weekdays[weekday]}, ${date.getUTCDate()} ${monthsLong[date.getUTCMonth()]}`;
    const future = index > sample;
    const rand = mulberry32(2026_0000 + index);
    // A week off in August, most weekends off, and the odd weekday too.
    const away = date.getUTCMonth() === 7 && date.getUTCDate() >= 10 && date.getUTCDate() <= 16;
    const off = away || rand() < (weekday === 5 ? 0.55 : weekday === 6 ? 0.45 : 0.04);
    let print: DayPrint | null = null;
    if (index === sample) {
      print = makePrint(sampleDay, 3);
    } else if (!future && !off) {
      const shape = shapes[rand() < 0.65 ? usual[weekday] : Object.keys(shapes)[Math.floor(rand() * 6)]];
      const day = makeDay(shape, rand);
      const draft = makePrint(day, 0);
      const rings = Number(draft.active >= 240) + Number(draft.breakCount >= 8) + Number(rand() < 0.55);
      print = { ...draft, ringsClosed: rings };
    }
    const counts = print !== null && print.active >= COLLECTED_MINUTES;
    if (!future) {
      streak = counts ? streak + 1 : 0;
      longestStreak = Math.max(longestStreak, streak);
    }
    if (counts && print) {
      collected += 1;
      active += print.active;
      print.minutes.forEach((m, h) => (rhythm[weekday][h] += m));
      for (const app of print.apps) {
        const entry = appTotals.get(app.app) ?? { app: app.app, category: app.category, total: 0, weeks: Array.from({ length: columns }, () => 0) };
        entry.total += app.total;
        entry.weeks[column] += app.total;
        appTotals.set(app.app, entry);
      }
    }
    days.push({ index, label, weekday, column, future, print: counts ? print : null, number: counts ? collected : null });
  }

  const topApps = [...appTotals.values()].sort((a, b) => b.total - a.total).slice(0, 5);
  return { days, months, columns, lead, sample, collected, active, longestStreak, topApps, rhythm };
}

export const sampleYear = buildYear();

export const printCategoryColor = (category: Category | null) => (category ? categories[category].color : "#94A3B8");

/** "rgb(34 197 94 / 0.5)" from "#22C55E" and 0.5. */
export function withAlpha(hex: string, alpha: number) {
  const n = parseInt(hex.slice(1), 16);
  return `rgb(${n >> 16} ${(n >> 8) & 255} ${n & 255} / ${alpha})`;
}
