import { Download04Icon } from "@hugeicons/core-free-icons";
import { CopyCommand } from "@/components/copy-command";
import { ProgressRing } from "@/components/replicas/progress-ring";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { Block, Section } from "@/components/ui/section";
import { site } from "@/lib/site";

export function FinalCTA() {
  return (
    <Section labelledBy="cta-title" className="border-t border-border">
      <Block className="relative overflow-hidden">
        <div className="grid grid-cols-1 items-center gap-10 p-5 sm:p-12 lg:grid-cols-[minmax(0,1fr)_auto] lg:gap-16 lg:p-16">
          <div>
            <h2
              id="cta-title"
              className="max-w-[18ch] text-[34px] leading-[1.04] font-medium tracking-[-0.04em] text-balance sm:text-[48px]"
            >
              Your next break is 20 minutes away.
            </h2>
            <p className="mt-5 max-w-[44ch] text-[16px] leading-relaxed text-muted-foreground">
              Install Eyezen, pick a rhythm and get back to work. It will tell you when to look up.
            </p>
            <div className="mt-8 flex flex-col gap-3 sm:max-w-[460px]">
              <Button asChild size="lg" className="self-start">
                <a href={site.dmg}>
                  <Icon icon={Download04Icon} size={18} />
                  Download for Mac
                </a>
              </Button>
              <CopyCommand />
              <p className="text-[13px] text-muted-foreground">
                Free to use, with no account and a free week of Pro. Requires {site.requirement}.
              </p>
            </div>
          </div>

          <div className="hidden justify-self-center lg:block" aria-hidden>
            <div className="rounded-full p-6 dark:shadow-[0_0_120px_-30px_var(--primary-glow)]">
              <ProgressRing progress={1} size={248} stroke={10} trackClassName="stroke-surface-2" barClassName="stroke-primary">
                <p className="tabular font-mono text-[52px] leading-none tracking-[-0.05em] text-foreground">20:00</p>
                <p className="mt-3 text-[13px] text-muted-foreground">until your next break</p>
              </ProgressRing>
            </div>
          </div>
        </div>
      </Block>
    </Section>
  );
}
