import { cn } from "@/lib/utils";

type ProgressRingProps = {
  /** 0 to 1, how much of the ring is filled */
  progress: number;
  size: number;
  stroke?: number;
  className?: string;
  trackClassName?: string;
  barClassName?: string;
  children?: React.ReactNode;
};

export function ProgressRing({
  progress,
  size,
  stroke = 8,
  className,
  trackClassName = "stroke-[var(--glass-button)]",
  barClassName = "stroke-primary",
  children,
}: ProgressRingProps) {
  const radius = (size - stroke) / 2;
  const circumference = 2 * Math.PI * radius;
  const clamped = Math.min(1, Math.max(0, progress));

  return (
    <div className={cn("relative grid place-items-center", className)} style={{ width: size, height: size }}>
      <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} className="absolute inset-0 -rotate-90" aria-hidden>
        <circle cx={size / 2} cy={size / 2} r={radius} fill="none" strokeWidth={stroke} className={trackClassName} />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          fill="none"
          strokeWidth={stroke}
          strokeLinecap="round"
          strokeDasharray={circumference}
          strokeDashoffset={circumference * (1 - clamped)}
          className={cn("transition-[stroke-dashoffset] duration-1000 ease-linear", barClassName)}
        />
      </svg>
      <div className="relative text-center">{children}</div>
    </div>
  );
}
