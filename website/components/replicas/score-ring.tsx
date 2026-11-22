import { CountUp } from "@/components/motion/count-up";
import { cn } from "@/lib/utils";

type ScoreRingProps = {
  /** 0 to 100 */
  value: number;
  size: number;
  stroke?: number;
  /** Small caption under the number. */
  caption?: string;
  /** Delay before the ring fills once the surrounding <Reveal> plays, in ms. */
  delay?: number;
  /** Ring only, for when the number is shown elsewhere. */
  hideNumber?: boolean;
  numberClassName?: string;
  captionClassName?: string;
  className?: string;
};

/** The eye-rest score: a 0–100 ring with a green-to-teal gradient. */
export function ScoreRing({
  value,
  size,
  stroke = 12,
  caption,
  delay = 0,
  hideNumber = false,
  numberClassName,
  captionClassName,
  className,
}: ScoreRingProps) {
  const radius = (size - stroke) / 2;
  const circumference = 2 * Math.PI * radius;
  const clamped = Math.min(100, Math.max(0, value));
  const gradientId = `eyezen-rest-${size}`;

  return (
    <div className={cn("relative grid shrink-0 place-items-center", className)} style={{ width: size, height: size }}>
      <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} className="absolute inset-0 -rotate-90 overflow-visible" aria-hidden>
        <defs>
          <linearGradient id={gradientId} x1="0" y1="1" x2="1" y2="0">
            <stop offset="0" stopColor="#22C55E" />
            <stop offset="1" stopColor="#5EEAD4" />
          </linearGradient>
        </defs>
        <circle cx={size / 2} cy={size / 2} r={radius} fill="none" strokeWidth={stroke} className="stroke-ribbon-track" />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          fill="none"
          stroke={`url(#${gradientId})`}
          strokeWidth={stroke}
          strokeLinecap="round"
          strokeDasharray={circumference}
          strokeDashoffset={circumference * (1 - clamped / 100)}
          className="m-ring dark:drop-shadow-[0_0_10px_rgb(94_234_212/0.35)]"
          style={{ "--ring-c": circumference, "--d": `${delay}ms` } as React.CSSProperties}
        />
      </svg>
      {!hideNumber && (
        <div className="relative text-center">
          <CountUp
            value={clamped}
            delay={delay}
            duration={1500}
            className={cn("block leading-none tracking-[-0.05em] text-foreground", numberClassName)}
          />
          {caption && <span className={cn("mt-1.5 block text-[12px] text-muted-foreground", captionClassName)}>{caption}</span>}
        </div>
      )}
    </div>
  );
}
