import { Download04Icon, LicenseIcon, ComputerIcon } from "@hugeicons/core-free-icons";
import { CopyCommand } from "@/components/copy-command";
import { DesktopPreview } from "@/components/replicas/desktop-preview";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { container } from "@/components/ui/section";
import { site } from "@/lib/site";

const rise = "animate-in fade-in slide-in-from-bottom-2 fill-mode-both duration-700 ease-out";

export function Hero() {
  return (
    <section aria-labelledby="hero-title" className="relative pt-28 pb-20 md:pt-36 md:pb-28">
      <div className={`${container} grid grid-cols-1 items-center gap-14 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.32fr)] lg:gap-12`}>
        <div className="max-w-[560px]">
          <a
            href="#exercises"
            className={`${rise} inline-flex items-center gap-2 rounded-full border border-border bg-surface py-1 pr-3 pl-1.5 text-[13px] text-muted-foreground shadow-block transition-colors hover:text-foreground`}
          >
            <span className="rounded-full bg-primary-soft px-2 py-0.5 text-[12px] text-primary-ink">2.0</span>
            Guided eye exercises and activity insights
          </a>

          <h1
            id="hero-title"
            className={`${rise} mt-7 text-[44px] leading-[1.02] font-medium tracking-[-0.045em] delay-75 sm:text-[60px] lg:text-[64px]`}
          >
            Focus deeply.
            <br />
            Rest your eyes.
          </h1>

          <p className={`${rise} mt-6 max-w-[46ch] text-[17px] leading-relaxed text-muted-foreground delay-150 text-pretty`}>
            Eyezen lives in your Mac&rsquo;s menu bar. It reminds you to look away every 20 minutes, walks you through
            a short eye exercise, and shows where your day went. Nothing leaves your Mac.
          </p>

          <div className={`${rise} mt-9 flex flex-col gap-3 delay-200`}>
            <div className="flex flex-wrap gap-3">
              <Button asChild size="lg">
                <a href={site.dmg}>
                  <Icon icon={Download04Icon} size={18} />
                  Download for Mac
                </a>
              </Button>
              <Button asChild size="lg" variant="secondary">
                <a href={site.repo} target="_blank" rel="noreferrer">
                  View source
                </a>
              </Button>
            </div>
            <CopyCommand className="max-w-[460px]" />
          </div>

          <ul className={`${rise} mt-6 flex flex-wrap gap-x-5 gap-y-2 text-[13px] text-muted-foreground delay-300`}>
            <li className="inline-flex items-center gap-1.5">
              <Icon icon={LicenseIcon} size={15} />
              Free and open source
            </li>
            <li className="inline-flex items-center gap-1.5">
              <Icon icon={ComputerIcon} size={15} />
              Requires {site.requirement}
            </li>
          </ul>
        </div>

        <DesktopPreview className="h-[610px] rounded-[20px] shadow-float sm:h-[640px] lg:mr-[calc((min(100vw,1200px)-100vw)/2-2rem)] lg:rounded-r-none lg:border-r-0" />
      </div>
    </section>
  );
}
