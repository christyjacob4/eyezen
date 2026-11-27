"use client";

import { AppIconArt, Mark } from "@/components/brand/art";
import { useBrand } from "@/components/brand/brand-provider";
import { type FontRole, fontStack, fontsFor, palettes, wordmarkFor } from "@/lib/brand/directions";
import { type LogoInfo, logos } from "@/lib/brand/logos";
import { cn } from "@/lib/utils";

const focusRing = "focus-visible:ring-2 focus-visible:ring-ring focus-visible:outline-none";

function UseButton({ active, onClick, label }: { active: boolean; onClick: () => void; label: string }) {
  return (
    <button
      type="button"
      aria-pressed={active}
      aria-label={label}
      onClick={onClick}
      className={cn(
        "shrink-0 rounded-[9px] px-3 py-1.5 text-[12.5px] font-medium transition-colors",
        active ? "bg-primary-soft text-primary-ink" : "border border-border text-foreground hover:bg-surface-2",
        focusRing,
      )}
    >
      {active ? "On the site" : "Use"}
    </button>
  );
}

function Lockup({ logo, dark }: { logo: LogoInfo; dark: boolean }) {
  const { selection } = useBrand();
  const wordmark = wordmarkFor(selection);
  const id = logo.id === "current" ? "ring" : logo.id;
  return (
    <div
      className="flex items-center gap-2 rounded-[12px] px-3.5 py-3 ring-1 ring-border"
      style={{ background: dark ? "var(--brand-night)" : "var(--brand-paper)", color: dark ? "#f5f5f4" : "var(--brand-ink)" }}
    >
      <Mark
        id={id}
        size={26}
        color={dark ? "#f5f5f4" : "var(--brand-ink)"}
        accent={dark ? "var(--brand-accent-bright)" : "var(--brand-accent)"}
      />
      <span
        className={cn("text-[17px] leading-none", selection.display !== "geist" && "brand-display")}
        style={{ fontWeight: wordmark.weight, letterSpacing: wordmark.tracking }}
      >
        {wordmark.text}
      </span>
    </div>
  );
}

/** Every logo, in whatever palette and type the page is set in. */
export function LogoGallery() {
  const { selection, setPart } = useBrand();
  return (
    <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
      {logos.map((logo) => {
        const active = selection.icon === logo.id;
        return (
          <article
            key={logo.id}
            className={cn("grid overflow-hidden rounded-[22px] border bg-surface", active ? "border-primary" : "border-border")}
          >
            <div className="grid grid-cols-2">
              <div
                className="grid aspect-[5/4] place-items-center"
                style={{ background: "radial-gradient(120% 90% at 30% 10%, var(--wall-1), var(--wall-2) 70%, var(--wall-3))" }}
              >
                <AppIconArt id={logo.id} size={112} title={`${logo.name} app icon`} />
              </div>
              <div className="grid aspect-[5/4] place-items-center bg-[radial-gradient(120%_90%_at_30%_10%,#26282d,#101113_70%)]">
                {logo.id === "current" ? (
                  <p className="px-4 text-center text-[12.5px] text-white/55">No dark version today</p>
                ) : (
                  <AppIconArt id={logo.id} size={112} appearance="dark" title={`${logo.name} app icon, dark`} />
                )}
              </div>
            </div>
            <div className="grid gap-4 p-5">
              <div className="flex items-start justify-between gap-3">
                <div>
                  <h3 className="text-[18px] leading-tight font-medium tracking-[-0.02em]">{logo.name}</h3>
                  <p className="mt-1 text-[13.5px] leading-snug text-muted-foreground">{logo.idea}</p>
                </div>
                <UseButton active={active} onClick={() => setPart("icon", logo.id)} label={`Use ${logo.name} on the site`} />
              </div>
              <div className="grid gap-1.5">
                <Lockup logo={logo} dark={false} />
                <Lockup logo={logo} dark />
              </div>
              <div className="flex flex-wrap items-end gap-x-4 gap-y-3">
                {[16, 32, 48].map((s) => (
                  <figure key={s} className="grid justify-items-center gap-1">
                    <AppIconArt id={logo.id} size={s} />
                    <figcaption className="font-mono text-[10.5px] text-faint-foreground">{s}</figcaption>
                  </figure>
                ))}
                <span className="ml-auto flex gap-1.5" aria-hidden>
                  {[false, true].map((dark) => (
                    <span
                      key={String(dark)}
                      className="inline-flex items-center gap-1 rounded-[6px] px-2 py-1"
                      style={{ background: dark ? "#1d1d1f" : "#ececee", color: dark ? "#f5f5f7" : "#1d1d1f" }}
                    >
                      <Mark id={logo.id === "current" ? "ring" : logo.id} size={15} />
                      <span className="font-mono text-[11px] tabular-nums">12:34</span>
                    </span>
                  ))}
                </span>
              </div>
            </div>
          </article>
        );
      })}
    </div>
  );
}

/** Every palette, light and dark, each scoped to itself. */
export function PaletteGallery() {
  const { selection, setPart } = useBrand();
  return (
    <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
      {palettes.map((p) => {
        const active = selection.palette === p.id;
        return (
          <article key={p.id} className={cn("rounded-[22px] border bg-surface p-4", active ? "border-primary" : "border-border")}>
            <div className="grid grid-cols-2 gap-1.5">
              {[p.light, p.dark].map((s, i) => (
                <div key={i} className="grid gap-2.5 rounded-[14px] p-3 ring-1 ring-black/5" style={{ background: s.background, color: s.foreground }}>
                  <span className="flex items-center gap-2">
                    <span data-brand-palette={p.id}>
                      <AppIconArt id={selection.icon === "current" ? "ring" : selection.icon} size={30} />
                    </span>
                    <span className="text-[13px] font-medium">{i ? "Dark" : "Light"}</span>
                  </span>
                  <span className="flex gap-1" aria-hidden>
                    {[s.surface3, s.muted, s.primary, s.support].map((c, j) => (
                      <span key={j} className="h-5 flex-1 rounded-[5px]" style={{ background: c }} />
                    ))}
                  </span>
                  <span className="flex items-center justify-between gap-2">
                    <span className="text-[11.5px]" style={{ color: s.muted }}>
                      12 of 20
                    </span>
                    <span className="rounded-[7px] px-2 py-0.5 text-[11.5px] font-medium" style={{ background: s.primaryInk, color: s.primaryForeground }}>
                      Break now
                    </span>
                  </span>
                </div>
              ))}
            </div>
            <div className="mt-3.5 flex items-start justify-between gap-3">
              <div>
                <h3 className="text-[16px] font-medium tracking-[-0.01em]">{p.name}</h3>
                <p className="mt-0.5 text-[13px] leading-snug text-muted-foreground">{p.note}</p>
              </div>
              <UseButton active={active} onClick={() => setPart("palette", p.id)} label={`Use the ${p.name} palette on the site`} />
            </div>
          </article>
        );
      })}
    </div>
  );
}

const TYPE_ROLES: { role: FontRole; title: string; sample: string }[] = [
  { role: "display", title: "Headlines", sample: "Look up. Rest your eyes." },
  { role: "body", title: "Text", sample: "Every twenty minutes, look at something twenty feet away for twenty seconds. Eyezen keeps the rhythm." },
  { role: "mono", title: "Numbers", sample: "12:34  20:00  0O 1lI" },
];

/** Every typeface, grouped by the job it can do. */
export function TypeGallery() {
  const { selection, setPart } = useBrand();
  return (
    <div className="grid gap-10">
      {TYPE_ROLES.map(({ role, title, sample }) => (
        <div key={role}>
          <h3 className="text-[15px] font-medium text-muted-foreground">{title}</h3>
          <div className="mt-3 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {fontsFor(role).map((f) => {
              const active = selection[role] === f.id;
              return (
                <article key={f.id} className={cn("grid content-between gap-4 rounded-[18px] border bg-surface p-4", active ? "border-primary" : "border-border")}>
                  <p
                    className={cn("leading-[1.15] text-foreground", role === "mono" && "text-primary-ink")}
                    style={{
                      fontFamily: fontStack(f),
                      fontSize: role === "display" ? 30 : role === "mono" ? 22 : 15,
                      lineHeight: role === "body" ? 1.5 : undefined,
                      fontWeight: role === "display" ? (f.weight ?? 500) : undefined,
                      letterSpacing: role === "display" ? (f.tracking ?? "-0.03em") : undefined,
                      fontVariationSettings: role === "display" ? f.variation : undefined,
                      fontVariantNumeric: role === "mono" ? "tabular-nums" : undefined,
                    }}
                  >
                    {sample}
                  </p>
                  <div className="flex items-end justify-between gap-3">
                    <div>
                      <p className="text-[13.5px] font-medium">{f.name}</p>
                      <p className="mt-0.5 text-[12px] leading-snug text-muted-foreground">{f.note}</p>
                    </div>
                    <UseButton active={active} onClick={() => setPart(role, f.id)} label={`Use ${f.name} for ${title.toLowerCase()}`} />
                  </div>
                </article>
              );
            })}
          </div>
        </div>
      ))}
    </div>
  );
}

/** Every logo at the sizes people actually see it. */
export function SmallSizes() {
  return (
    <div className="overflow-x-auto rounded-[20px] border border-border bg-surface">
      <table className="w-full min-w-[640px] text-left text-[13px]">
        <thead className="text-muted-foreground">
          <tr className="border-b border-border">
            <th className="px-5 py-3 font-medium">Logo</th>
            <th className="px-5 py-3 font-medium">16</th>
            <th className="px-5 py-3 font-medium">32</th>
            <th className="px-5 py-3 font-medium">64</th>
            <th className="px-5 py-3 font-medium">Favicon</th>
            <th className="px-5 py-3 font-medium">Menu bar, light</th>
            <th className="px-5 py-3 font-medium">Menu bar, dark</th>
          </tr>
        </thead>
        <tbody>
          {logos.map((l) => {
            const mark = l.id === "current" ? "ring" : l.id;
            return (
              <tr key={l.id} className="border-b border-border last:border-0">
                <td className="px-5 py-4 text-foreground">{l.name}</td>
                {[16, 32, 64].map((s) => (
                  <td key={s} className="px-5 py-4">
                    <AppIconArt id={l.id} size={s} />
                  </td>
                ))}
                <td className="px-5 py-4">
                  <Mark id={mark} size={16} color="var(--foreground)" accent="var(--primary)" />
                </td>
                {[false, true].map((dark) => (
                  <td key={String(dark)} className="px-5 py-4">
                    <span
                      className="inline-flex items-center gap-1.5 rounded-[7px] px-2.5 py-1.5"
                      style={{ background: dark ? "#1d1d1f" : "#ececee", color: dark ? "#f5f5f7" : "#1d1d1f" }}
                    >
                      <Mark id={mark} size={16} />
                      <span className="font-mono text-[12px] tabular-nums">12:34</span>
                    </span>
                  </td>
                ))}
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}
