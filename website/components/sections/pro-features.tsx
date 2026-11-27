import { Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { Block, Section, SectionHeader } from "@/components/ui/section";
import { proFeatures } from "@/lib/pro";

export function ProFeatures() {
  return (
    <Section id="what-pro-adds" labelledBy="pro-features-title" className="border-t border-border">
      <SectionHeader
        id="pro-features-title"
        title="What Pro adds"
        description="Five additions to the free app. Like the rest of Eyezen, your data stays on your Mac."
      />

      <div className="mt-14 grid grid-cols-1 gap-3 md:grid-cols-2">
        {proFeatures.map((feature) => (
          <Block key={feature.title} className="p-6 md:p-7">
            <span className="grid size-10 place-items-center rounded-[10px] bg-primary-soft text-primary-ink">
              <Icon icon={feature.icon} size={19} />
            </span>
            <h3 className="mt-5 text-[17px] font-medium tracking-[-0.01em] text-foreground">{feature.title}</h3>
            <p className="mt-1.5 text-[14.5px] leading-relaxed text-muted-foreground">{feature.lead}</p>
            <ul className="mt-5 space-y-2.5 border-t border-border pt-5">
              {feature.details.map((detail) => (
                <li key={detail} className="flex gap-3 text-[14px] leading-snug text-foreground">
                  <Icon icon={Tick02Icon} size={16} className="mt-px text-primary-ink" />
                  {detail}
                </li>
              ))}
            </ul>
          </Block>
        ))}
      </div>
    </Section>
  );
}
