import { Download04Icon, LicenseIcon, Mail01Icon } from "@hugeicons/core-free-icons";
import { BuyProButton } from "@/components/buy-pro-button";
import { ProSettings } from "@/components/replicas/pro-settings";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { container } from "@/components/ui/section";
import { site } from "@/lib/site";

const rise = "animate-in fade-in slide-in-from-bottom-2 fill-mode-both duration-700 ease-out";

export function ProHero() {
  return (
    <section aria-labelledby="pro-title" className="relative pt-28 pb-20 md:pt-36 md:pb-28">
      <div className={`${container} grid grid-cols-1 items-center gap-14 lg:grid-cols-2 lg:gap-16`}>
        <div className="max-w-[580px]">
          <p
            className={`${rise} inline-flex items-center gap-2 rounded-full border border-border bg-surface py-1 pr-3 pl-1.5 text-[13px] text-muted-foreground shadow-block`}
          >
            <span className="rounded-full bg-primary-soft px-2 py-0.5 text-[12px] text-primary-ink">Eyezen Pro</span>
            A free week with every download
          </p>

          <h1
            id="pro-title"
            className={`${rise} mt-7 text-[40px] leading-[1.04] font-medium tracking-[-0.045em] text-balance delay-75 sm:text-[54px] lg:text-[58px]`}
          >
            See where your time goes, and make Eyezen yours.
          </h1>

          <p className={`${rise} mt-6 max-w-[46ch] text-[17px] leading-relaxed text-muted-foreground delay-150 text-pretty`}>
            Eyezen Pro adds activity insights, your own break screen, schedules and automation, and your full history.
            It&rsquo;s {site.pro.price}, once, with every future update included.
          </p>

          <div className={`${rise} mt-9 flex flex-wrap gap-3 delay-200`}>
            <BuyProButton />
            <Button asChild size="lg" variant="secondary">
              <a href={site.dmg}>
                <Icon icon={Download04Icon} size={18} />
                Download free
              </a>
            </Button>
          </div>

          <ul className={`${rise} mt-6 flex flex-wrap gap-x-5 gap-y-2 text-[13px] text-muted-foreground delay-300`}>
            <li className="inline-flex items-center gap-1.5">
              <Icon icon={LicenseIcon} size={15} />
              No subscription, no account
            </li>
            <li className="inline-flex items-center gap-1.5">
              <Icon icon={Mail01Icon} size={15} />
              Your key by email, right after checkout
            </li>
          </ul>
        </div>

        <figure className={`${rise} delay-200`}>
          <ProSettings />
          <figcaption className="mt-3 text-[13px] text-muted-foreground">
            Settings › Eyezen Pro in the app. Paste your key there and Pro unlocks.
          </figcaption>
        </figure>
      </div>
    </section>
  );
}
