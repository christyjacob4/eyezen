import { ImageResponse } from "next/og";

export const alt = "Eyezen: focus deeply, rest your eyes. A free, open-source menu bar app for macOS 26.";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

const RING = 300;
const STROKE = 16;
const R = (RING - STROKE) / 2;
const C = 2 * Math.PI * R;

export default function OpengraphImage() {
  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          padding: "80px 96px",
          background: "#fafaf9",
          color: "#1c1917",
          fontFamily: "sans-serif",
        }}
      >
        <div style={{ display: "flex", flexDirection: "column", maxWidth: 640 }}>
          <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
            <svg width="56" height="56" viewBox="0 0 512 512">
              <rect x="16" y="16" width="480" height="480" rx="120" fill="#16a34a" />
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
            <span style={{ fontSize: 34, letterSpacing: -0.5 }}>Eyezen</span>
          </div>
          <div style={{ display: "flex", flexDirection: "column", marginTop: 48, fontSize: 76, lineHeight: 1.04, letterSpacing: -3 }}>
            <span>Focus deeply.</span>
            <span>Rest your eyes.</span>
          </div>
          <div style={{ marginTop: 32, fontSize: 28, lineHeight: 1.4, color: "#6b6560" }}>
            Free, open-source break reminders, eye exercises and private insights for your Mac.
          </div>
        </div>
        <div style={{ display: "flex", position: "relative", width: RING, height: RING }}>
          <svg width={RING} height={RING} viewBox={`0 0 ${RING} ${RING}`} style={{ position: "absolute", top: 0, left: 0 }}>
            <circle cx={RING / 2} cy={RING / 2} r={R} fill="none" stroke="#eeedeb" strokeWidth={STROKE} />
            <circle
              cx={RING / 2}
              cy={RING / 2}
              r={R}
              fill="none"
              stroke="#16a34a"
              strokeWidth={STROKE}
              strokeLinecap="round"
              strokeDasharray={`${C * 0.63} ${C}`}
              transform={`rotate(-90 ${RING / 2} ${RING / 2})`}
            />
          </svg>
          <div
            style={{
              position: "absolute",
              top: 0,
              left: 0,
              width: RING,
              height: RING,
              display: "flex",
              flexDirection: "column",
              alignItems: "center",
              justifyContent: "center",
            }}
          >
            <span style={{ fontSize: 64, letterSpacing: -2 }}>12:34</span>
            <span style={{ fontSize: 20, color: "#6b6560", marginTop: 8 }}>until your next break</span>
          </div>
        </div>
      </div>
    ),
    size,
  );
}
