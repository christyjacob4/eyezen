import { cn } from "@/lib/utils";

/** The page's gutters. Sections run edge to edge; their content stops here. */
export const wide = "mx-auto w-full max-w-[1480px] px-5 sm:px-8 lg:px-[3.4vw] min-[1600px]:px-14";

const grounds = {
  ink: "bg-ink text-cream",
  cream: "bg-cream text-ink",
  sky: "bg-sky text-ink",
  pale: "bg-pale text-ink",
  leaf: "bg-leaf text-ink [--soft:90%]",
};

/** A full-width block of one flat colour. */
export function Ground({
  color,
  id,
  labelledBy,
  className,
  children,
}: {
  color: keyof typeof grounds;
  id?: string;
  labelledBy: string;
  className?: string;
  children: React.ReactNode;
}) {
  return (
    <section id={id} aria-labelledby={labelledBy} className={cn("relative scroll-mt-0 py-20 sm:py-28 lg:py-[118px]", grounds[color], className)}>
      {children}
    </section>
  );
}

export const headline = "display text-[clamp(40px,4.75vw,80px)] leading-[0.98]";

/** A headline in the middle with a line under it. */
export function CenterHead({ id, title, children, className }: { id: string; title: React.ReactNode; children?: React.ReactNode; className?: string }) {
  return (
    <div className={cn("mx-auto max-w-[860px] text-center", className)}>
      <h2 id={id} className={headline}>
        {title}
      </h2>
      {children && <p className="mx-auto mt-5 max-w-[36em] text-[clamp(17px,1.3vw,20px)] soft leading-[1.45] text-balance">{children}</p>}
    </div>
  );
}

/** A headline on the left, its explanation on the right. */
export function SplitHead({ id, title, children }: { id: string; title: React.ReactNode; children: React.ReactNode }) {
  return (
    <div className="grid gap-x-10 gap-y-5 lg:grid-cols-[minmax(0,1.72fr)_minmax(0,1fr)]">
      <h2 id={id} className={cn(headline, "max-w-[13em]")}>
        {title}
      </h2>
      <p className="max-w-[32em] text-[clamp(17px,1.3vw,20px)] soft leading-[1.45] text-pretty lg:pt-2.5">{children}</p>
    </div>
  );
}
