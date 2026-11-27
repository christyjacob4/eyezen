import { container } from "@/components/ui/section";
import { site } from "@/lib/site";

const facts = [
  { value: "20 s every 20 min", label: "The 20-20-20 rule, out of the box" },
  { value: "100% on-device", label: "Your activity never leaves your Mac" },
  { value: "0 accounts", label: "Install it and you're done" },
  { value: "Free to use", label: `Pro is ${site.pro.price} once, after a free week` },
];

export function Facts() {
  return (
    <section aria-label="Eyezen at a glance" className="border-y border-border bg-surface">
      <dl className={`${container} grid grid-cols-2 lg:grid-cols-4`}>
        {facts.map((fact, i) => (
          <div
            key={fact.value}
            className={[
              "flex flex-col gap-1.5 py-7 sm:py-9",
              i % 2 === 1 ? "border-l border-border pl-4 sm:pl-8" : "pr-4 lg:pr-8",
              i >= 2 ? "border-t border-border lg:border-t-0" : "",
              i === 2 ? "lg:border-l lg:pl-8" : "",
            ].join(" ")}
          >
            <dt className="text-[19px] tracking-[-0.02em] text-foreground sm:text-[22px]">{fact.value}</dt>
            <dd className="text-[13px] leading-snug text-muted-foreground">{fact.label}</dd>
          </div>
        ))}
      </dl>
    </section>
  );
}
