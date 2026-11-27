import Link from "next/link";
import { Download04Icon, GiftIcon, Tick02Icon } from "@hugeicons/core-free-icons";
import { BuyProButton } from "@/components/buy-pro-button";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { Block, Section, SectionHeader } from "@/components/ui/section";
import { freeFeatures, proFeatures } from "@/lib/pro";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

export function Pricing({
  title = (
    <>
      Free to use.
      <br />
      Pro is {site.pro.price}, once.
    </>
  ),
  description = "Breaks, eye exercises and Smart Pause are free, with no account and no time limit. Eyezen Pro is one payment with every future update included, and every download starts with a free week of it.",
  showProLink = true,
  className,
}: {
  title?: React.ReactNode;
  description?: React.ReactNode;
  /** Links to /pro. Off on /pro itself. */
  showProLink?: boolean;
  className?: string;
}) {
  return (
    <Section id="pricing" labelledBy="pricing-title" className={cn("border-t border-border", className)}>
      <SectionHeader id="pricing-title" title={title} description={description} />

      <div className="mt-14 grid grid-cols-1 gap-3 md:grid-cols-2">
        <Block className="flex flex-col p-6 sm:p-8">
          <h3 className="text-[15px] font-medium text-foreground">Free</h3>
          <Price amount="$0" note="for as long as you like" />
          <p className="mt-3 max-w-[42ch] text-[14px] leading-relaxed text-muted-foreground text-pretty">
            Everything you need to take good breaks, with no account and no time limit.
          </p>
          <div className="mt-6">
            <Button asChild size="lg" variant="secondary">
              <a href={site.dmg}>
                <Icon icon={Download04Icon} size={18} />
                Download free
              </a>
            </Button>
          </div>

          <div className="mt-8 border-t border-border pt-6">
            <h4 className="text-[13px] text-muted-foreground">Included</h4>
            <ul className="mt-4 space-y-3">
              {freeFeatures.map((feature) => (
                <li key={feature} className="flex gap-3 text-[14px] leading-snug text-foreground">
                  <Icon icon={Tick02Icon} size={16} className="mt-px text-muted-foreground" />
                  {feature}
                </li>
              ))}
            </ul>
          </div>

          <div className="mt-auto pt-8">
            <p className="flex items-start gap-3 rounded-[10px] bg-surface-2 p-4 text-[13.5px] leading-relaxed text-muted-foreground">
              <Icon icon={GiftIcon} size={17} className="mt-0.5 text-primary-ink" />
              <span>
                <span className="text-foreground">Every download includes a free week of Pro</span>, with everything
                unlocked. No key needed.
              </span>
            </p>
          </div>
        </Block>

        <Block className="flex flex-col border-primary/45 p-6 sm:p-8 dark:border-primary/30 dark:shadow-[0_0_90px_-45px_var(--primary-glow)]">
          <div className="flex flex-wrap items-center justify-between gap-x-3 gap-y-2">
            <h3 className="text-[15px] font-medium text-foreground">Eyezen Pro</h3>
            <span className="rounded-full bg-primary-soft px-2.5 py-0.5 text-[12px] text-primary-ink">
              Free for your first week
            </span>
          </div>
          <Price amount={site.pro.price} note="once" />
          <p className="mt-3 max-w-[42ch] text-[14px] leading-relaxed text-muted-foreground text-pretty">
            A lifetime license, with every future update included.
          </p>
          <div className="mt-6 flex flex-col gap-3">
            <BuyProButton className="self-start" />
            <p className="text-[13px] leading-relaxed text-muted-foreground">
              No subscription, no account. Your license key arrives by email right after checkout.
            </p>
          </div>

          <div className="mt-8 border-t border-border pt-6">
            <h4 className="text-[13px] text-muted-foreground">Everything in Free, plus</h4>
            <ul className="mt-4 space-y-4">
              {proFeatures.map((feature) => (
                <li key={feature.title} className="flex gap-3">
                  <span className="grid size-8 shrink-0 place-items-center rounded-[8px] bg-primary-soft text-primary-ink">
                    <Icon icon={feature.icon} size={16} />
                  </span>
                  <div>
                    <p className="text-[14px] leading-snug font-medium text-foreground">{feature.title}</p>
                    <p className="mt-1 text-[13.5px] leading-relaxed text-muted-foreground">{feature.blurb}</p>
                  </div>
                </li>
              ))}
            </ul>
          </div>
        </Block>
      </div>

      <div className="mt-6 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between sm:gap-8">
        <p className="max-w-[70ch] text-[14px] leading-relaxed text-muted-foreground text-pretty">
          After the free week, Pro features lock until you buy Eyezen Pro. Nothing you&rsquo;ve recorded is lost, and
          it all comes back when you unlock it.
        </p>
        {showProLink && (
          <Button asChild variant="secondary" size="sm" className="self-start sm:self-auto">
            <Link href="/pro">More about Eyezen Pro</Link>
          </Button>
        )}
      </div>
    </Section>
  );
}

function Price({ amount, note }: { amount: string; note: string }) {
  return (
    <p className="mt-5 flex items-baseline gap-2">
      <span className="text-[44px] leading-none font-medium tracking-[-0.045em] text-foreground">{amount}</span>
      <span className="text-[15px] text-muted-foreground">{note}</span>
    </p>
  );
}
