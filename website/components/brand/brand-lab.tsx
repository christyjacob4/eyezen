"use client";

import { type ReactNode, useEffect, useId, useState, useSyncExternalStore } from "react";
import { AppIconArt } from "@/components/brand/art";
import { useBrand } from "@/components/brand/brand-provider";
import { Logo } from "@/components/ui/logo";
import {
  type BrandFont,
  type FontRole,
  directions,
  fontById,
  fontStack,
  fontsFor,
  paletteById,
  palettes,
} from "@/lib/brand/directions";
import { logoById, logos } from "@/lib/brand/logos";
import { cn } from "@/lib/utils";

const PRODUCTION_HOSTS = new Set(["eyezen.dev", "www.eyezen.dev"]);
const OPEN_KEY = "eyezen-brand-lab-open";
const TAB_KEY = "eyezen-brand-lab-tab";

type Tab = "logo" | "colour" | "type";
const TABS: { id: Tab; label: string }[] = [
  { id: "logo", label: "Logo" },
  { id: "colour", label: "Colour" },
  { id: "type", label: "Type" },
];

// Browser state the panel reads, as stores so the static HTML hydrates cleanly.
const noSubscribe = () => () => {};
const isLabHost = () => !PRODUCTION_HOSTS.has(window.location.hostname) && window.location.pathname.startsWith("/brand");
const subscribeTheme = (onChange: () => void) => {
  const observer = new MutationObserver(onChange);
  observer.observe(document.documentElement, { attributes: true, attributeFilter: ["class"] });
  return () => observer.disconnect();
};
const isDark = () => document.documentElement.classList.contains("dark");

/** A string kept in localStorage that components can subscribe to. */
function storedValue(key: string, fallback: string) {
  const listeners = new Set<() => void>();
  return {
    subscribe(onChange: () => void) {
      listeners.add(onChange);
      return () => listeners.delete(onChange);
    },
    get() {
      try {
        return localStorage.getItem(key) ?? fallback;
      } catch {
        return fallback;
      }
    },
    set(value: string) {
      try {
        localStorage.setItem(key, value);
      } catch {}
      for (const listener of listeners) listener();
    },
  };
}
const openStore = storedValue(OPEN_KEY, "1");
const tabStore = storedValue(TAB_KEY, "logo");

const setTheme = (dark: boolean) => {
  const root = document.documentElement;
  root.classList.toggle("dark", dark);
  root.style.setProperty("color-scheme", dark ? "dark" : "light");
  try {
    localStorage.setItem("theme", dark ? "dark" : "light");
  } catch {}
};

const focusRing = "focus-visible:ring-2 focus-visible:ring-ring focus-visible:outline-none";

/**
 * A floating panel for trying logos, colours and type on the live page. Shown
 * on localhost and preview deploys only, never on eyezen.dev.
 */
export function BrandLab() {
  const { selection, chooseDirection, shuffle, reset, shareUrl } = useBrand();
  const visible = useSyncExternalStore(noSubscribe, isLabHost, () => false);
  const dark = useSyncExternalStore(subscribeTheme, isDark, () => false);
  const open = useSyncExternalStore(openStore.subscribe, () => openStore.get() !== "0", () => true);
  const tab = useSyncExternalStore(tabStore.subscribe, () => tabStore.get() as Tab, () => "logo" as Tab);
  const [copied, setCopied] = useState(false);
  const titleId = useId();
  const tabsId = useId();

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") openStore.set("0");
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open]);

  if (!visible) return null;

  const preset = directions.find((d) => d.id === selection.direction);

  const copyLink = async () => {
    try {
      await navigator.clipboard.writeText(shareUrl());
      setCopied(true);
      setTimeout(() => setCopied(false), 1600);
    } catch {
      setCopied(false);
    }
  };

  if (!open) {
    return (
      <button
        type="button"
        onClick={() => openStore.set("1")}
        className={cn(
          "fixed right-3 bottom-3 z-[80] inline-flex items-center gap-2 rounded-full border border-border bg-surface/95 py-1.5 pr-3.5 pl-1.5 text-[13px] font-medium text-foreground shadow-float backdrop-blur-xl transition-colors hover:bg-surface-2 sm:right-4 sm:bottom-4",
          focusRing,
        )}
        aria-expanded={false}
      >
        <AppIconArt id={selection.icon} size={28} />
        Brand lab
      </button>
    );
  }

  return (
    <div
      role="dialog"
      aria-labelledby={titleId}
      className="fixed right-3 bottom-3 z-[80] flex max-h-[min(72dvh,calc(100dvh-1.5rem))] w-[min(392px,calc(100vw-1.5rem))] flex-col overflow-hidden rounded-[20px] border border-border bg-surface/95 text-foreground shadow-float backdrop-blur-xl sm:right-4 sm:bottom-4 sm:max-h-[calc(100dvh-2rem)]"
    >
      <div className="flex items-center gap-3 px-4 pt-3.5 pb-3">
        <AppIconArt id={selection.icon} size={34} className="-m-0.5 shrink-0" />
        <div className="min-w-0 flex-1">
          <p id={titleId} className="text-[14px] leading-tight font-semibold tracking-[-0.01em]">
            Brand lab
          </p>
          <p className="truncate text-[12px] text-muted-foreground">{preset ? `${preset.name} preset` : "Your own mix"}</p>
        </div>
        <a href="/brand" className={cn("rounded-[8px] px-2.5 py-1.5 text-[12.5px] font-medium text-primary-ink hover:bg-surface-2", focusRing)}>
          All options
        </a>
        <button
          type="button"
          onClick={() => openStore.set("0")}
          aria-label="Minimize brand lab"
          className={cn("grid size-8 place-items-center rounded-[8px] text-muted-foreground hover:bg-surface-2 hover:text-foreground", focusRing)}
        >
          <svg viewBox="0 0 16 16" width="14" height="14" aria-hidden>
            <path d="M4 6l4 4 4-4" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" />
          </svg>
        </button>
      </div>

      <div className="border-b border-border pb-3">
        <p className="px-4 pb-1.5 text-[12px] text-muted-foreground">Start from a preset</p>
        <div className="flex gap-1.5 overflow-x-auto px-4 pb-0.5 [scrollbar-width:none]">
          {directions.map((d) => {
            const active = selection.direction === d.id;
            return (
              <button
                key={d.id}
                type="button"
                aria-pressed={active}
                title={d.idea}
                onClick={() => chooseDirection(d.id)}
                className={cn(
                  "flex shrink-0 items-center gap-1.5 rounded-full border py-1 pr-3 pl-1 text-[12.5px] transition-colors",
                  active ? "border-primary bg-primary-soft font-medium" : "border-border hover:bg-surface-2",
                  focusRing,
                )}
              >
                <span className="pointer-events-none" data-brand-palette={d.palette}>
                  <AppIconArt id={d.icon} size={24} />
                </span>
                {d.name}
              </button>
            );
          })}
        </div>
      </div>

      <div role="tablist" aria-label="What to change" className="mx-4 mt-3 grid grid-cols-3 rounded-[11px] bg-surface-2 p-0.5">
        {TABS.map((t) => (
          <button
            key={t.id}
            type="button"
            role="tab"
            id={`${tabsId}-${t.id}`}
            aria-selected={tab === t.id}
            aria-controls={`${tabsId}-${t.id}-panel`}
            onClick={() => tabStore.set(t.id)}
            className={cn(
              "rounded-[9px] py-1.5 text-[13px] transition-colors",
              tab === t.id ? "bg-surface font-medium text-foreground shadow-block" : "text-muted-foreground hover:text-foreground",
              focusRing,
            )}
          >
            {t.label}
          </button>
        ))}
      </div>

      <div
        role="tabpanel"
        id={`${tabsId}-${tab}-panel`}
        aria-labelledby={`${tabsId}-${tab}`}
        className="overflow-y-auto overscroll-contain px-4 pt-3 pb-4"
      >
        {tab === "logo" ? <LogoTab /> : tab === "colour" ? <ColourTab dark={dark} /> : <TypeTab />}
      </div>

      <div className="flex items-center gap-1 border-t border-border px-3 py-2.5">
        <button
          type="button"
          onClick={shuffle}
          className={cn("inline-flex items-center gap-1.5 rounded-[8px] px-2.5 py-1.5 text-[12.5px] font-medium hover:bg-surface-2", focusRing)}
        >
          <svg viewBox="0 0 16 16" width="14" height="14" aria-hidden>
            <path
              d="M2 4.5h2.2c1.2 0 2.3.6 3 1.6l1.6 2.3c.7 1 1.8 1.6 3 1.6H14M2 11.5h2.2c1 0 1.9-.4 2.6-1.1M9.2 5.6c.7-.7 1.6-1.1 2.6-1.1H14M12 2.5l2 2-2 2M12 9.5l2 2-2 2"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.4"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
          </svg>
          Shuffle
        </button>
        <button
          type="button"
          onClick={reset}
          className={cn("rounded-[8px] px-2.5 py-1.5 text-[12.5px] text-muted-foreground hover:bg-surface-2 hover:text-foreground", focusRing)}
        >
          Back to today
        </button>
        <button
          type="button"
          onClick={copyLink}
          className={cn(
            "ml-auto rounded-[9px] bg-primary-ink px-3 py-1.5 text-[12.5px] font-medium text-primary-foreground focus-visible:ring-offset-2",
            focusRing,
          )}
          aria-live="polite"
        >
          {copied ? "Link copied" : "Copy link"}
        </button>
      </div>
    </div>
  );
}

function Segmented<T extends string>({
  label,
  value,
  options,
  onChange,
}: {
  label: string;
  value: T;
  options: { value: T; label: ReactNode }[];
  onChange: (value: T) => void;
}) {
  return (
    <div className="flex items-center justify-between gap-3">
      <span className="text-[12.5px] text-muted-foreground">{label}</span>
      <div role="group" aria-label={label} className="inline-flex rounded-[10px] bg-surface-2 p-0.5">
        {options.map((o) => (
          <button
            key={o.value}
            type="button"
            aria-pressed={value === o.value}
            onClick={() => onChange(o.value)}
            className={cn(
              "rounded-[8px] px-2.5 py-1 text-[12.5px] transition-colors",
              value === o.value ? "bg-surface font-medium text-foreground shadow-block" : "text-muted-foreground hover:text-foreground",
              focusRing,
            )}
          >
            {o.label}
          </button>
        ))}
      </div>
    </div>
  );
}

function LogoTab() {
  const { selection, setPart } = useBrand();
  const info = logoById(selection.icon);
  return (
    <div className="grid gap-3.5">
      <div className="grid grid-cols-[minmax(0,1fr)_auto] items-center gap-3 rounded-[14px] bg-surface-2 p-3">
        <div className="min-w-0">
          <Logo className="origin-left scale-[1.15]" />
          <p className="mt-2 text-[12px] leading-snug text-muted-foreground">{info.idea}</p>
        </div>
        <div className="flex gap-1">
          <AppIconArt id={selection.icon} size={52} title={`${info.name} app icon`} />
          {selection.icon !== "current" ? <AppIconArt id={selection.icon} size={52} appearance="dark" title={`${info.name} app icon, dark`} /> : null}
        </div>
      </div>

      <div role="group" aria-label="Logo" className="grid grid-cols-4 gap-1">
        {logos.map((l) => {
          const active = selection.icon === l.id;
          return (
            <button
              key={l.id}
              type="button"
              aria-pressed={active}
              title={l.idea}
              onClick={() => setPart("icon", l.id)}
              className={cn(
                "grid justify-items-center gap-0.5 rounded-[12px] border px-1 pt-1 pb-1.5 transition-colors",
                active ? "border-primary bg-primary-soft" : "border-transparent hover:bg-surface-2",
                focusRing,
              )}
            >
              <AppIconArt id={l.id} size={50} />
              <span className={cn("w-full truncate text-center text-[11.5px]", active ? "font-medium text-foreground" : "text-muted-foreground")}>
                {l.name}
              </span>
            </button>
          );
        })}
      </div>

      <div className="grid gap-2 border-t border-border pt-3">
        <Segmented
          label="Logo on the site"
          value={selection.logoStyle}
          options={[
            { value: "tile", label: "App icon" },
            { value: "mark", label: "Flat mark" },
          ]}
          onChange={(v) => setPart("logoStyle", v)}
        />
        <Segmented
          label="Name"
          value={selection.wordmark}
          options={[
            { value: "title", label: "Eyezen" },
            { value: "lower", label: "eyezen" },
          ]}
          onChange={(v) => setPart("wordmark", v)}
        />
      </div>
    </div>
  );
}

function ColourTab({ dark }: { dark: boolean }) {
  const { selection, setPart } = useBrand();
  return (
    <div className="grid gap-3.5">
      <Segmented
        label="Appearance"
        value={dark ? "dark" : "light"}
        options={[
          { value: "light", label: "Light" },
          { value: "dark", label: "Dark" },
        ]}
        onChange={(v) => setTheme(v === "dark")}
      />
      <div role="group" aria-label="Palette" className="grid grid-cols-2 gap-1.5">
        {palettes.map((p) => {
          const active = selection.palette === p.id;
          const s = dark ? p.dark : p.light;
          return (
            <button
              key={p.id}
              type="button"
              aria-pressed={active}
              title={p.note}
              onClick={() => setPart("palette", p.id)}
              className={cn(
                "grid gap-1.5 rounded-[12px] border p-1.5 pb-2 text-left transition-colors",
                active ? "border-primary bg-primary-soft" : "border-border hover:bg-surface-2",
                focusRing,
              )}
            >
              <span className="flex h-9 overflow-hidden rounded-[8px] ring-1 ring-black/10" aria-hidden style={{ background: s.background }}>
                <span className="flex-[1.4]" style={{ background: s.background }} />
                <span className="flex-1" style={{ background: s.surface3 }} />
                <span className="flex-[1.6]" style={{ background: s.primary }} />
                <span className="flex-[0.8]" style={{ background: s.support }} />
                <span className="flex-1" style={{ background: s.foreground }} />
              </span>
              <span className={cn("px-0.5 text-[12.5px]", active && "font-medium")}>{p.name}</span>
            </button>
          );
        })}
      </div>
      <p className="text-[12px] leading-snug text-muted-foreground">{paletteById(selection.palette).note}</p>
    </div>
  );
}

const SAMPLES: Record<FontRole, { label: string; text: string; size: number }> = {
  display: { label: "Headlines", text: "Look up. Rest your eyes.", size: 23 },
  body: { label: "Text", text: "Every twenty minutes, look at something twenty feet away for thirty seconds.", size: 13.5 },
  mono: { label: "Numbers", text: "12:34  0O 1lI 5S", size: 17 },
};

function TypeTab() {
  const { selection, setPart } = useBrand();
  return (
    <div className="grid gap-3">
      {(["display", "body", "mono"] as const).map((role) => (
        <FontPicker key={role} role={role} value={selection[role]} onChange={(v) => setPart(role, v)} />
      ))}
    </div>
  );
}

function sampleStyle(f: BrandFont, role: FontRole) {
  return {
    fontFamily: fontStack(f),
    fontSize: SAMPLES[role].size,
    ...(role === "display"
      ? { fontWeight: f.weight ?? 500, letterSpacing: f.tracking ?? "-0.03em", fontVariationSettings: f.variation }
      : role === "mono"
        ? { fontVariantNumeric: "tabular-nums" as const }
        : {}),
  };
}

function FontPicker({ role, value, onChange }: { role: FontRole; value: string; onChange: (value: string) => void }) {
  const id = useId();
  const sample = SAMPLES[role];
  const font = fontById(value);
  return (
    <div className="rounded-[14px] border border-border p-3">
      <div className="grid grid-cols-[76px_minmax(0,1fr)] items-center gap-2">
        <label htmlFor={id} className="text-[12.5px] text-muted-foreground">
          {sample.label}
        </label>
        <select
          id={id}
          value={value}
          onChange={(e) => onChange(e.target.value)}
          className={cn("h-8 w-full rounded-[9px] border border-border bg-surface px-2 text-[12.5px] text-foreground", focusRing)}
        >
          {fontsFor(role).map((f) => (
            <option key={f.id} value={f.id}>
              {f.name}
            </option>
          ))}
        </select>
      </div>
      <p className={cn("mt-2.5 leading-snug text-foreground", role === "mono" && "text-primary-ink")} style={sampleStyle(font, role)}>
        {sample.text}
      </p>
      <p className="mt-1.5 text-[11.5px] leading-snug text-faint-foreground">{font.note}</p>
    </div>
  );
}
