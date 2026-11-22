import { cn } from "@/lib/utils";
import { formatMinutes } from "@/lib/sample-data";

type CountUpProps = {
  value: number;
  /** "duration" treats the value as minutes and counts up as "5h 12m". */
  format?: "number" | "duration";
  prefix?: string;
  suffix?: string;
  /** Delay before counting, in ms, once the surrounding <Reveal> plays. */
  delay?: number;
  duration?: number;
  className?: string;
};

/**
 * A number that counts up from zero when its <Reveal> ancestor plays. Pure
 * CSS (see `.m-count` in globals.css): the final value is always rendered as
 * real text, and a CSS counter animates over it.
 */
export function CountUp({ value, format = "number", prefix = "", suffix = "", delay = 0, duration, className }: CountUpProps) {
  const text = format === "duration" ? formatMinutes(value) : `${prefix}${value}${suffix}`;
  const style = {
    "--count": value,
    "--d": `${delay}ms`,
    ...(duration ? { "--count-duration": `${duration}ms` } : {}),
  } as React.CSSProperties;

  return (
    <span className={cn("m-count tabular", className)}>
      <span className="m-count-value">{text}</span>
      <span
        aria-hidden
        className="m-count-anim"
        data-format={format === "duration" && value >= 60 ? "duration" : undefined}
        data-prefix={prefix}
        data-suffix={format === "duration" && value < 60 ? "m" : suffix}
        style={style}
      />
    </span>
  );
}
