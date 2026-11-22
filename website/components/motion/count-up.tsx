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

type DurationCountUpProps = {
  /** Minutes. */
  value: number;
  delay?: number;
  duration?: number;
  className?: string;
  /** Classes for the "h" and "m", which the app sets smaller and dimmer than the digits. */
  unitClassName?: string;
};

/** "5h 12m" with styled units, counting up like <CountUp>. */
export function DurationCountUp({ value, delay = 0, duration, className, unitClassName }: DurationCountUpProps) {
  const h = Math.floor(value / 60);
  const m = value % 60;
  const style = {
    "--count": value,
    "--d": `${delay}ms`,
    ...(duration ? { "--count-duration": `${duration}ms` } : {}),
  } as React.CSSProperties;
  const part = (text: number, format: "hours" | "minutes") => (
    <span className="m-count tabular">
      <span className="m-count-value">{text}</span>
      <span aria-hidden className="m-count-anim" data-format={format} style={style} />
    </span>
  );

  return (
    <span className={cn("whitespace-nowrap", className)}>
      <span className="sr-only">{formatMinutes(value)}</span>
      <span aria-hidden>
        {part(h, "hours")}
        <span className={unitClassName}>h</span> {part(m, "minutes")}
        <span className={unitClassName}>m</span>
      </span>
    </span>
  );
}
