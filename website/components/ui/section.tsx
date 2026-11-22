import { cn } from "@/lib/utils";

export const container = "mx-auto w-full max-w-[1200px] px-4 sm:px-6 lg:px-8";

export function Section({
  id,
  className,
  children,
  labelledBy,
}: {
  id?: string;
  className?: string;
  children: React.ReactNode;
  labelledBy?: string;
}) {
  return (
    <section id={id} aria-labelledby={labelledBy} className={cn("py-24 md:py-32", className)}>
      <div className={container}>{children}</div>
    </section>
  );
}

export function SectionHeader({
  id,
  title,
  description,
  className,
}: {
  id: string;
  title: React.ReactNode;
  description: React.ReactNode;
  className?: string;
}) {
  return (
    <div className={cn("grid grid-cols-1 gap-5 md:grid-cols-2 md:items-end md:gap-12", className)}>
      <h2
        id={id}
        className="max-w-[18ch] text-[32px] leading-[1.06] font-medium tracking-[-0.035em] text-balance sm:text-[40px] lg:text-[46px]"
      >
        {title}
      </h2>
      <p className="max-w-[50ch] text-[16px] leading-relaxed text-muted-foreground text-pretty md:justify-self-end md:pb-1.5">
        {description}
      </p>
    </div>
  );
}

/** A bordered surface: the basic "block" every section is built from. */
export function Block({ className, children }: { className?: string; children: React.ReactNode }) {
  return (
    <div className={cn("rounded-[14px] border border-border bg-surface shadow-block", className)}>{children}</div>
  );
}
