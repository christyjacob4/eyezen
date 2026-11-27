"use client";

import { useSyncExternalStore } from "react";
import {
  type BrandSelection,
  defaultSelection,
  directionById,
  directions,
  fontsFor,
  palettes,
  sanitizeSelection,
  selectionFor,
} from "@/lib/brand/directions";
import { logos } from "@/lib/brand/logos";
import { STORAGE_KEY } from "@/lib/brand/script";

const KEYS = ["palette", "display", "body", "mono", "icon", "logoStyle", "wordmark"] as const;
type PartKey = (typeof KEYS)[number];
const URL_KEYS = ["brand", ...KEYS];

export function readSelection(search: string, stored: string | null): BrandSelection {
  const params = new URLSearchParams(search);
  let base = defaultSelection;
  if (stored) {
    try {
      base = sanitizeSelection({ ...defaultSelection, ...(JSON.parse(stored) as Partial<BrandSelection>) });
    } catch {
      base = defaultSelection;
    }
  }
  const brand = params.get("brand");
  if (brand && directions.some((d) => d.id === brand)) base = selectionFor(directionById(brand));
  const next: Record<string, string> = { ...base };
  for (const key of KEYS) {
    const value = params.get(key);
    if (value) next[key] = value;
  }
  if (KEYS.some((k) => params.get(k))) next.direction = brand ?? "custom";
  return sanitizeSelection(next);
}

/** Sets the data attributes the generated brand CSS keys off. */
export function applySelection(root: HTMLElement, s: BrandSelection) {
  const set = (name: string, value: string, fallback: string) => {
    if (value === fallback) root.removeAttribute(name);
    else root.setAttribute(name, value);
  };
  set("data-brand-palette", s.palette, "current");
  set("data-brand-display", s.display, "geist");
  set("data-brand-body", s.body, "geist");
  set("data-brand-mono", s.mono, "geist-mono");
}

/*
 * The selection lives in a small store outside React: it's read once from
 * the URL and storage (the same values the pre-paint script in
 * lib/brand/script.ts already applied), and every change updates the page's
 * attributes, storage and any component using `useBrand`.
 */
let current: BrandSelection | null = null;
const listeners = new Set<() => void>();

function snapshot(): BrandSelection {
  if (!current) {
    let stored: string | null = null;
    try {
      stored = localStorage.getItem(STORAGE_KEY);
    } catch {
      stored = null;
    }
    current = readSelection(window.location.search, stored);
  }
  return current;
}

function commit(next: BrandSelection) {
  current = next;
  applySelection(document.documentElement, next);
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(next));
  } catch {
    // Private windows can refuse storage; the choice just won't persist.
  }
  // Once the choice is saved, a shared link's parameters would only undo it on reload.
  const url = new URL(window.location.href);
  if (URL_KEYS.some((k) => url.searchParams.has(k))) {
    for (const k of URL_KEYS) url.searchParams.delete(k);
    window.history.replaceState(window.history.state, "", url);
  }
  for (const listener of listeners) listener();
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

const serverSnapshot = () => defaultSelection;
const pick = <T,>(items: T[], not?: T) => {
  const pool = items.length > 1 ? items.filter((i) => i !== not) : items;
  return pool[Math.floor(Math.random() * pool.length)];
};

const actions = {
  /** Apply a whole direction: palette, type and logo together. */
  chooseDirection: (id: string) => commit(selectionFor(directionById(id))),
  /** Change one part, which turns the selection into a custom mix (how the logo and name show doesn't count). */
  setPart: <K extends PartKey>(key: K, value: BrandSelection[K]) => {
    const s = snapshot();
    const cosmetic = key === "logoStyle" || key === "wordmark";
    commit({ ...s, [key]: value, direction: cosmetic ? s.direction : "custom" });
  },
  /** A random logo, palette and type, keeping how the logo and name are shown. */
  shuffle: () => {
    const s = snapshot();
    commit({
      ...s,
      direction: "custom",
      icon: pick(
        logos.filter((l) => l.id !== "current").map((l) => l.id),
        s.icon,
      ),
      palette: pick(
        palettes.map((p) => p.id),
        s.palette,
      ),
      display: pick(
        fontsFor("display").map((f) => f.id),
        s.display,
      ),
      body: pick(
        fontsFor("body").map((f) => f.id),
        s.body,
      ),
      mono: pick(
        fontsFor("mono").map((f) => f.id),
        s.mono,
      ),
    });
  },
  reset: () => commit(defaultSelection),
  /** A link that opens the site with this selection. */
  shareUrl: () => {
    const s = snapshot();
    const url = new URL(window.location.href);
    url.search = "";
    const preset = directions.find((d) => d.id === s.direction);
    if (preset) {
      url.searchParams.set("brand", s.direction);
      const base = selectionFor(preset);
      for (const key of KEYS) if (s[key] !== base[key]) url.searchParams.set(key, String(s[key]));
    } else {
      for (const key of KEYS) url.searchParams.set(key, String(s[key]));
    }
    return url.toString();
  },
};

/** The current selection; on the server and before hydration, the site as it ships. */
export function useBrand() {
  const selection = useSyncExternalStore(subscribe, snapshot, serverSnapshot);
  return { selection, ...actions };
}
