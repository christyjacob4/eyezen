import { FireIcon, SparklesIcon, ViewIcon } from "@hugeicons/core-free-icons";
import type { IconSvgElement } from "@hugeicons/react";
import { ImageResponse } from "next/og";
import {
  RIBBON_END,
  RIBBON_START,
  categories,
  dayStats,
  formatHour,
  formatMinutes,
  peakLabel,
  sampleDate,
  sampleDay,
  topApps,
} from "@/lib/sample-data";

export const alt =
  "An Eyezen Focus Card with sample data: 5h 12m focused, 14 breaks, 92% eyes rested, a 6-day streak and the day's rhythm. Eyezen is a free menu bar app for macOS 26.";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

/*
 * A pixel-for-pixel take on the Focus Card replica (components/replicas/
 * focus-card.tsx) at its native 1200 × 630. Satori only does flexbox, so the
 * layout is rebuilt here with inline styles from the same sample data.
 */

const INK = "#F1F5F2";
const MUTED = "rgba(255,255,255,0.58)";
const RIBBON_W = 1200 - 64 * 2;

function HugeIcon({ icon, size: s, color }: { icon: IconSvgElement; size: number; color: string }) {
  return (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none" style={{ color }}>
      {(icon as unknown as [string, Record<string, string>][]).map(([, attrs], i) => (
        <path
          key={i}
          d={attrs.d}
          stroke={color}
          strokeWidth={1.8}
          strokeLinecap="round"
          strokeLinejoin="round"
          fill="none"
        />
      ))}
    </svg>
  );
}

function Logo({ s }: { s: number }) {
  return (
    <svg width={s} height={s} viewBox="0 0 512 512">
      <defs>
        <linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#22C55E" />
          <stop offset="1" stopColor="#15803D" />
        </linearGradient>
      </defs>
      <rect x="16" y="16" width="480" height="480" rx="120" fill="url(#g)" />
      <circle cx="256" cy="256" r="124" fill="none" stroke="#fff" strokeOpacity="0.28" strokeWidth="40" />
      <circle
        cx="256"
        cy="256"
        r="124"
        fill="none"
        stroke="#fff"
        strokeWidth="40"
        strokeLinecap="round"
        strokeDasharray="584 779"
        transform="rotate(-90 256 256)"
      />
      <circle cx="256" cy="256" r="46" fill="#fff" />
    </svg>
  );
}

function MiniRing({ value, s }: { value: number; s: number }) {
  const c = 2 * Math.PI * 9;
  return (
    <svg width={s} height={s} viewBox="0 0 24 24">
      <defs>
        <linearGradient id="r" x1="0" y1="1" x2="1" y2="0">
          <stop offset="0" stopColor="#22C55E" />
          <stop offset="1" stopColor="#5EEAD4" />
        </linearGradient>
      </defs>
      <circle cx="12" cy="12" r="9" fill="none" stroke="rgba(255,255,255,0.12)" strokeWidth="3.5" />
      <circle
        cx="12"
        cy="12"
        r="9"
        fill="none"
        stroke="url(#r)"
        strokeWidth="3.5"
        strokeLinecap="round"
        strokeDasharray={`${c * (value / 100)} ${c}`}
        transform="rotate(-90 12 12)"
      />
    </svg>
  );
}

export default function OpengraphImage() {
  const span = RIBBON_END - RIBBON_START;
  const x = (m: number) => ((m - RIBBON_START) / span) * RIBBON_W;
  const hours = Array.from({ length: span / 60 + 1 }, (_, i) => RIBBON_START / 60 + i);
  const apps = topApps.slice(0, 3);

  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          flexDirection: "column",
          position: "relative",
          padding: "50px 64px 46px",
          background: "#070B09",
          color: INK,
          fontFamily: "sans-serif",
        }}
      >
        {/* Aurora and dot grid, drawn as SVG so resvg handles the gradients and the pattern */}
        <svg width="1200" height="630" viewBox="0 0 1200 630" style={{ position: "absolute", top: 0, left: 0 }}>
          <defs>
            <radialGradient id="a1" cx="1060" cy="-50" r="560" gradientUnits="userSpaceOnUse" gradientTransform="translate(1060 -50) scale(1.15 0.85) translate(-1060 50)">
              <stop offset="0" stopColor="#22C55E" stopOpacity="0.38" />
              <stop offset="1" stopColor="#22C55E" stopOpacity="0" />
            </radialGradient>
            <radialGradient id="a2" cx="1240" cy="270" r="360" gradientUnits="userSpaceOnUse">
              <stop offset="0" stopColor="#5EEAD4" stopOpacity="0.17" />
              <stop offset="1" stopColor="#5EEAD4" stopOpacity="0" />
            </radialGradient>
            <radialGradient id="a3" cx="-60" cy="700" r="560" gradientUnits="userSpaceOnUse">
              <stop offset="0" stopColor="#16A34A" stopOpacity="0.16" />
              <stop offset="1" stopColor="#16A34A" stopOpacity="0" />
            </radialGradient>
            <radialGradient id="fade" cx="960" cy="60" r="900" gradientUnits="userSpaceOnUse">
              <stop offset="0.1" stopColor="#fff" stopOpacity="1" />
              <stop offset="0.75" stopColor="#fff" stopOpacity="0" />
            </radialGradient>
            <mask id="m">
              <rect width="1200" height="630" fill="url(#fade)" />
            </mask>
            <pattern id="dots" x="12" y="12" width="24" height="24" patternUnits="userSpaceOnUse">
              <circle cx="12" cy="12" r="1.5" fill="#fff" fillOpacity="0.1" />
            </pattern>
          </defs>
          <rect width="1200" height="630" fill="url(#a1)" />
          <rect width="1200" height="630" fill="url(#a2)" />
          <rect width="1200" height="630" fill="url(#a3)" />
          <rect width="1200" height="630" fill="url(#dots)" mask="url(#m)" />
        </svg>

        {/* Header */}
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
            <Logo s={44} />
            <span style={{ fontSize: 30, letterSpacing: -0.6 }}>Eyezen</span>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 14, fontSize: 22, color: "rgba(255,255,255,0.55)" }}>
            <span
              style={{
                fontSize: 16,
                padding: "4px 12px",
                borderRadius: 999,
                border: "1px solid rgba(255,255,255,0.16)",
                color: "rgba(255,255,255,0.6)",
              }}
            >
              Sample day
            </span>
            <span>{sampleDate.long}</span>
          </div>
        </div>

        {/* Big number */}
        <div style={{ display: "flex", alignItems: "baseline", gap: 20, marginTop: 34 }}>
          <span style={{ fontSize: 128, lineHeight: 0.9, letterSpacing: -7 }}>{formatMinutes(dayStats.focus)}</span>
          <span style={{ fontSize: 26, color: "rgba(255,255,255,0.6)" }}>focused today</span>
        </div>

        {/* Stats */}
        <div style={{ display: "flex", alignItems: "center", gap: 34, marginTop: 26, fontSize: 24, color: MUTED }}>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <HugeIcon icon={ViewIcon} size={24} color="#5EEAD4" />
            <span style={{ color: INK }}>{dayStats.breaksTaken}</span>
            <span>breaks</span>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <MiniRing value={dayStats.eyesRested} s={24} />
            <span style={{ color: INK }}>{dayStats.eyesRested}%</span>
            <span>eyes rested</span>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <HugeIcon icon={FireIcon} size={24} color="#FB923C" />
            <span style={{ color: INK }}>{dayStats.streakDays}-day</span>
            <span>streak</span>
          </div>
        </div>

        {/* Rhythm ribbon */}
        <div style={{ display: "flex", flexDirection: "column", marginTop: 36, width: RIBBON_W }}>
          <div style={{ display: "flex", position: "relative", height: 19 }}>
            {sampleDay.breaks.map((t) => (
              <div
                key={t}
                style={{
                  position: "absolute",
                  top: 0,
                  left: x(t) - 2,
                  width: 4,
                  height: 11,
                  borderRadius: 4,
                  background: "#5EEAD4",
                  boxShadow: "0 0 8px rgba(94,234,212,0.6)",
                }}
              />
            ))}
          </div>
          <div
            style={{
              display: "flex",
              position: "relative",
              height: 34,
              borderRadius: 10,
              overflow: "hidden",
              background: "rgba(255,255,255,0.06)",
            }}
          >
            {sampleDay.segments.map((s, i) => {
              const joined = sampleDay.segments[i + 1]?.start === s.end;
              return (
                <div
                  key={s.start}
                  style={{
                    position: "absolute",
                    top: 0,
                    left: x(s.start),
                    width: x(s.end) - x(s.start) - (joined ? 2 : 0),
                    height: 34,
                    borderRadius: 4,
                    backgroundColor: categories[s.category].color,
                    backgroundImage: "linear-gradient(to bottom, rgba(255,255,255,0.14), rgba(255,255,255,0) 60%)",
                  }}
                />
              );
            })}
          </div>
          <div style={{ display: "flex", position: "relative", height: 18, marginTop: 10, fontSize: 15, color: "rgba(255,255,255,0.45)" }}>
            {hours.map((h, i) => {
              const last = i === hours.length - 1;
              const label = h === 12 || i === 0 || last ? formatHour(h) : formatHour(h, false);
              const width = 60;
              const left = (i / (hours.length - 1)) * RIBBON_W;
              return (
                <div
                  key={h}
                  style={{
                    position: "absolute",
                    top: 0,
                    left: i === 0 ? 0 : last ? left - width : left - width / 2,
                    width,
                    display: "flex",
                    justifyContent: i === 0 ? "flex-start" : last ? "flex-end" : "center",
                  }}
                >
                  {label}
                </div>
              );
            })}
          </div>
        </div>

        {/* Top apps */}
        <div style={{ display: "flex", gap: 40, marginTop: 30 }}>
          {apps.map((app) => (
            <div key={app.app} style={{ display: "flex", flexDirection: "column", flex: 1 }}>
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline" }}>
                <span style={{ fontSize: 22, color: "rgba(255,255,255,0.9)" }}>{app.app}</span>
                <span style={{ fontSize: 19, color: "rgba(255,255,255,0.55)" }}>{formatMinutes(app.minutes)}</span>
              </div>
              <div style={{ display: "flex", marginTop: 10, height: 8, borderRadius: 8, background: "rgba(255,255,255,0.08)" }}>
                <div
                  style={{
                    width: `${(app.minutes / apps[0].minutes) * 100}%`,
                    height: 8,
                    borderRadius: 8,
                    background: categories[app.category].color,
                  }}
                />
              </div>
            </div>
          ))}
        </div>

        {/* Footer */}
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginTop: "auto" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 10, fontSize: 21, color: "rgba(255,255,255,0.8)" }}>
            <HugeIcon icon={SparklesIcon} size={22} color="#5EEAD4" />
            <span>
              Peak focus {peakLabel} · Longest streak {formatMinutes(dayStats.longest)}
            </span>
          </div>
          <span style={{ fontSize: 19, color: "rgba(255,255,255,0.45)" }}>Eyezen for Mac</span>
        </div>
      </div>
    ),
    size,
  );
}
