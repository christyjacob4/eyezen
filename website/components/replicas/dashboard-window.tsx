"use client";

import { useState } from "react";
import {
  Activity01Icon,
  Calendar03Icon,
  EyeIcon,
  LockIcon,
  ViewIcon,
} from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { formatDuration } from "@/lib/format";
import { cn } from "@/lib/utils";
import { AppGlyph, type AppName } from "./app-glyph";

// Sample day, internally consistent: 3h 12m of activity between 9:00 and 13:40.
const hours = [
  { hour: 8, code: 0, web: 0, other: 0 },
  { hour: 9, code: 22, web: 12, other: 6 },
  { hour: 10, code: 38, web: 8, other: 2 },
  { hour: 11, code: 30, web: 14, other: 4 },
  { hour: 12, code: 8, web: 10, other: 2 },
  { hour: 13, code: 24, web: 10, other: 2 },
  { hour: 14, code: 0, web: 0, other: 0, future: true },
  { hour: 15, code: 0, web: 0, other: 0, future: true },
  { hour: 16, code: 0, web: 0, other: 0, future: true },
  { hour: 17, code: 0, web: 0, other: 0, future: true },
];

const series = [
  { key: "code", label: "Code", className: "bg-series-code" },
  { key: "web", label: "Web", className: "bg-series-web" },
  { key: "other", label: "Other", className: "bg-series-chat" },
] as const;

const apps: { app: AppName; name: string; minutes: number }[] = [
  { app: "xcode", name: "Xcode", minutes: 80 },
  { app: "chrome", name: "Chrome", minutes: 54 },
  { app: "ghostty", name: "Ghostty", minutes: 42 },
  { app: "slack", name: "Slack", minutes: 10 },
  { app: "figma", name: "Figma", minutes: 6 },
];

const sites = [
  { domain: "github.com", minutes: 24 },
  { domain: "developer.apple.com", minutes: 14 },
  { domain: "youtube.com", minutes: 9 },
  { domain: "stackoverflow.com", minutes: 7 },
];

const sessions = [
  { project: "eyezen", title: "Add camera and mic detection to smart pause", minutes: 26 },
  { project: "website", title: "Rebuild the landing page with Geist", minutes: 11 },
  { project: "dotfiles", title: "Speed up zsh startup", minutes: 5 },
];

const stats = [
  { label: "Focus time", value: "3h 12m", detail: "Longest 46m" },
  { label: "Screen time", value: "5h 40m", detail: "Since 9:04" },
  { label: "Breaks", value: "9 of 12", detail: "1 skipped · 2 away" },
  { label: "Eye-care score", value: "90%", detail: "Breaks rested vs. due" },
];

const nav = [
  { label: "Today", icon: Calendar03Icon, active: true },
  { label: "Activity", icon: Activity01Icon },
  { label: "Breaks", icon: ViewIcon },
  { label: "Exercises", icon: EyeIcon },
];

export function DashboardWindow({ className }: { className?: string }) {
  return (
    <div
      className={cn(
        "overflow-hidden rounded-[20px] border border-border bg-surface shadow-float",
        className,
      )}
    >
      <div className="flex h-11 items-center border-b border-border bg-surface-2/60 px-4">
        <div className="flex gap-2" aria-hidden>
          <span className="size-3 rounded-full bg-[#ff5f57]" />
          <span className="size-3 rounded-full bg-[#febc2e]" />
          <span className="size-3 rounded-full bg-[#28c840]" />
        </div>
        <p className="flex-1 pr-12 text-center text-[13px] text-muted-foreground">Eyezen</p>
      </div>

      <div className="flex">
        <aside className="hidden w-[200px] shrink-0 flex-col border-r border-border bg-surface-2/40 p-3 md:flex" aria-label="Dashboard sections (illustration)">
          <ul className="space-y-0.5">
            {nav.map((item) => (
              <li
                key={item.label}
                className={cn(
                  "flex items-center gap-2.5 rounded-[8px] px-2.5 py-1.5 text-[13px]",
                  item.active ? "bg-surface text-foreground shadow-block ring-1 ring-border" : "text-muted-foreground",
                )}
              >
                <Icon icon={item.icon} size={15} />
                {item.label}
              </li>
            ))}
          </ul>
          <p className="mt-auto flex items-center gap-2 px-2.5 pt-6 text-[12px] text-muted-foreground">
            <Icon icon={LockIcon} size={13} />
            Stored on this Mac
          </p>
        </aside>

        <div className="min-w-0 flex-1 p-4 sm:p-6">
          <div className="flex flex-wrap items-end justify-between gap-3">
            <div>
              <p className="text-[20px] tracking-[-0.02em] text-foreground">Today</p>
              <p className="text-[13px] text-muted-foreground">Sunday, November 22</p>
            </div>
            <div className="flex rounded-[8px] border border-border bg-surface-2 p-0.5 text-[12px] text-muted-foreground" aria-hidden>
              <span className="px-2 py-1">‹</span>
              <span className="rounded-[6px] bg-surface px-2.5 py-1 text-foreground shadow-block ring-1 ring-border">Today</span>
              <span className="px-2 py-1">›</span>
            </div>
          </div>

          <dl className="mt-5 grid grid-cols-2 gap-2.5 lg:grid-cols-4">
            {stats.map((stat) => (
              <div key={stat.label} className="rounded-[12px] border border-border bg-surface p-3.5">
                <dt className="text-[12px] text-muted-foreground">{stat.label}</dt>
                <dd className="tabular mt-1 text-[20px] tracking-[-0.02em] text-foreground">{stat.value}</dd>
                <dd className="mt-0.5 text-[11.5px] text-muted-foreground">{stat.detail}</dd>
              </div>
            ))}
          </dl>

          <HourlyChart />

          <div className="mt-2.5 grid grid-cols-1 gap-2.5 lg:grid-cols-2">
            <Panel title="Top apps">
              <ul className="space-y-2.5">
                {apps.map((item) => (
                  <li key={item.name} className="flex items-center gap-3">
                    <AppGlyph app={item.app} size={20} />
                    <span className="w-16 shrink-0 truncate text-[13px] text-foreground">{item.name}</span>
                    <span className="h-1.5 flex-1 rounded-full bg-surface-2">
                      <span className="block h-full rounded-full bg-primary/70" style={{ width: `${(item.minutes / 80) * 100}%` }} />
                    </span>
                    <span className="tabular w-12 shrink-0 text-right font-mono text-[12px] text-muted-foreground">
                      {formatDuration(item.minutes * 60)}
                    </span>
                  </li>
                ))}
              </ul>
            </Panel>
            <Panel title="Top sites">
              <ul className="space-y-2.5">
                {sites.map((site) => (
                  <li key={site.domain} className="flex items-center gap-3">
                    <span className="grid size-5 shrink-0 place-items-center rounded-[5px] bg-surface-2 text-[10px] text-muted-foreground uppercase">
                      {site.domain[0]}
                    </span>
                    <span className="min-w-0 flex-1 truncate text-[13px] text-foreground">{site.domain}</span>
                    <span className="h-1.5 w-16 shrink-0 rounded-full bg-surface-2 sm:w-24">
                      <span className="block h-full rounded-full bg-series-web/70" style={{ width: `${(site.minutes / 24) * 100}%` }} />
                    </span>
                    <span className="tabular w-10 shrink-0 text-right font-mono text-[12px] text-muted-foreground">
                      {formatDuration(site.minutes * 60)}
                    </span>
                  </li>
                ))}
              </ul>
            </Panel>
          </div>

          <Panel title="Claude Code sessions" className="mt-2.5">
            <ul className="divide-y divide-border">
              {sessions.map((s) => (
                <li
                  key={s.title}
                  className="grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-x-3 gap-y-1 py-2.5 first:pt-0 last:pb-0"
                >
                  <span className="col-start-1 row-start-1 justify-self-start rounded-[6px] bg-surface-2 px-2 py-0.5 font-mono text-[11.5px] text-foreground">
                    {s.project}
                  </span>
                  <span className="col-span-3 row-start-2 text-[13px] text-muted-foreground sm:col-span-1 sm:col-start-2 sm:row-start-1 sm:truncate">
                    {s.title}
                  </span>
                  <span className="tabular col-start-3 row-start-1 justify-self-end font-mono text-[12px] text-muted-foreground">
                    {formatDuration(s.minutes * 60)}
                  </span>
                </li>
              ))}
            </ul>
          </Panel>
        </div>
      </div>
    </div>
  );
}

function Panel({ title, className, children }: { title: string; className?: string; children: React.ReactNode }) {
  return (
    <section className={cn("rounded-[12px] border border-border bg-surface p-4", className)}>
      <h4 className="mb-3.5 text-[13px] text-foreground">{title}</h4>
      {children}
    </section>
  );
}

function HourlyChart() {
  const [hovered, setHovered] = useState<number | null>(null);
  const max = 60;

  return (
    <section className="mt-2.5 rounded-[12px] border border-border bg-surface p-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h4 className="text-[13px] text-foreground">Timeline</h4>
        <ul className="flex gap-4 text-[12px] text-muted-foreground">
          {series.map((s) => (
            <li key={s.key} className="inline-flex items-center gap-1.5">
              <span className={cn("size-2 rounded-[2px]", s.className)} />
              {s.label}
            </li>
          ))}
        </ul>
      </div>

      <div className="relative mt-4 h-40" aria-hidden>
        <div className="absolute inset-0 flex flex-col justify-between">
          {[60, 30, 0].map((v) => (
            <div key={v} className="flex items-center gap-2">
              <span className="tabular w-6 text-right font-mono text-[10px] text-faint-foreground">{v}m</span>
              <span className="h-px flex-1 bg-border" />
            </div>
          ))}
        </div>
        <div className="absolute inset-y-0 right-0 left-8 flex items-end gap-1.5 sm:gap-3">
          {hours.map((h, i) => {
            const total = h.code + h.web + h.other;
            return (
              <div
                key={h.hour}
                className="relative flex h-full flex-1 flex-col justify-end"
                onMouseEnter={() => setHovered(i)}
                onMouseLeave={() => setHovered(null)}
              >
                {h.future ? (
                  <div className="h-1 rounded-full bg-surface-2" />
                ) : (
                  <div className="flex flex-col-reverse gap-[2px]" style={{ height: `${(total / max) * 100}%` }}>
                    {series.map((s) =>
                      h[s.key] > 0 ? (
                        <span
                          key={s.key}
                          className={cn(
                            "w-full transition-opacity first:rounded-b-[2px] last:rounded-t-[4px]",
                            s.className,
                            hovered !== null && hovered !== i && "opacity-40",
                          )}
                          style={{ flexGrow: h[s.key], flexBasis: 0 }}
                        />
                      ) : null,
                    )}
                  </div>
                )}
                {hovered === i && !h.future && total > 0 && (
                  <div className="pointer-events-none absolute bottom-[calc(100%+6px)] left-1/2 z-10 w-max -translate-x-1/2 rounded-[8px] border border-border bg-surface px-2.5 py-2 text-[11.5px] shadow-float">
                    <p className="text-foreground">
                      {h.hour}:00 to {h.hour + 1}:00
                    </p>
                    {series.map((s) => (
                      <p key={s.key} className="tabular flex items-center gap-1.5 text-muted-foreground">
                        <span className={cn("size-1.5 rounded-[2px]", s.className)} />
                        {s.label} {h[s.key]}m
                      </p>
                    ))}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      </div>
      <div className="mt-2 flex gap-1.5 pl-8 sm:gap-3" aria-hidden>
        {hours.map((h) => (
          <span key={h.hour} className="tabular flex-1 text-center font-mono text-[10px] text-muted-foreground">
            {h.hour}
          </span>
        ))}
      </div>

      <table className="sr-only">
        <caption>Sample activity per hour, in minutes</caption>
        <thead>
          <tr>
            <th scope="col">Hour</th>
            {series.map((s) => (
              <th key={s.key} scope="col">
                {s.label}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {hours
            .filter((h) => !h.future)
            .map((h) => (
              <tr key={h.hour}>
                <th scope="row">{h.hour}:00</th>
                <td>{h.code}</td>
                <td>{h.web}</td>
                <td>{h.other}</td>
              </tr>
            ))}
        </tbody>
      </table>
    </section>
  );
}
