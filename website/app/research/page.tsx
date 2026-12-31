import type { Metadata, ResolvingMetadata } from "next";
import { ArrowUpRight01Icon } from "@hugeicons/core-free-icons";
import { DotPicture } from "@/components/dots/dot-picture";
import { Closing } from "@/components/home/closing";
import { Ground, SplitHead, wide } from "@/components/home/layout";
import { Page } from "@/components/home/page-shell";
import { Icon } from "@/components/ui/icon";
import { plot } from "@/lib/dots/rows";
import { studies } from "@/lib/research";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

const title = "The science of looking up · Eyezen";
const description = "Published studies on the 20-20-20 rule, blinking exercises and short breaks, and what they found.";

export async function generateMetadata(_props: unknown, parent: ResolvingMetadata): Promise<Metadata> {
  // Setting openGraph and twitter here replaces the root's, so carry over its social image.
  const { openGraph, twitter } = await parent;
  return {
    title,
    description,
    alternates: { canonical: "/research" },
    openGraph: { type: "article", siteName: site.name, title, description, url: "/research", images: openGraph?.images },
    twitter: { card: "summary_large_image", title, description, images: twitter?.images },
  };
}

/** A hundred blinks, the incomplete ones in yellow. */
const blinks = (incomplete: number) => plot(20, 5, (x, y) => (y * 20 + x < incomplete ? "y" : "g"));
/** Seconds as dots, a tenth each. */
const seconds = (tenths: number, ink: string) => plot(20, 5, (x, y) => (y * 20 + x < tenths ? ink : undefined));

function Before({ when, value, rows, dim = false }: { when: string; value: string; rows: string[]; dim?: boolean }) {
  return (
    <div>
      <DotPicture rows={rows} size={0.76} />
      <p className="mt-4 flex items-baseline justify-between gap-4">
        <span className={cn("text-[17px]", dim && "text-current/75")}>{when}</span>
        <span className="display text-[38px] leading-none">{value}</span>
      </p>
    </div>
  );
}

export default function ResearchPage() {
  return (
    <Page>
      <section aria-labelledby="research-title" className="bg-sky pt-[132px] pb-20 text-ink sm:pt-[168px] lg:pb-[118px]">
        <div className={wide}>
          <div className="mx-auto max-w-[980px] text-center">
            <h1 id="research-title" className="display text-[clamp(46px,6.2vw,104px)] leading-[0.96]">
              The science of looking up
            </h1>
            <p className="mx-auto mt-6 max-w-[36em] text-[clamp(18px,1.4vw,22px)] leading-[1.42] text-ink/80 text-balance">
              Reminders ease tired eyes. Blinking well keeps them comfortable. Short breaks bring your energy back.
            </p>
          </div>

          <div className="mt-14 grid gap-4 lg:mt-20 lg:grid-cols-2 lg:gap-6">
            <article className="rounded-[10px] bg-ink p-6 text-cream sm:p-8 lg:p-10">
              <h2 className="display text-[clamp(28px,2.4vw,38px)] leading-[1.05] tracking-[-0.035em]">Fewer half-finished blinks</h2>
              <div className="mt-8 grid gap-8 sm:grid-cols-2 sm:gap-10">
                <Before when="Before" value="54%" rows={blinks(54)} dim />
                <Before when="After 4 weeks" value="34%" rows={blinks(34)} />
              </div>
              <p className="mt-8 text-[17px] leading-[1.45] text-cream/75">
                Each dot is one blink in a hundred. The yellow ones didn&rsquo;t close all the way.{" "}
                <a href="https://doi.org/10.1016/j.clae.2020.04.014" target="_blank" rel="noreferrer" className="underline decoration-current/40 underline-offset-[4px]">
                  Kim et al., 2021
                </a>
              </p>
            </article>
            <article className="rounded-[10px] bg-cream p-6 sm:p-8 lg:p-10">
              <h2 className="display text-[clamp(28px,2.4vw,38px)] leading-[1.05] tracking-[-0.035em]">Tears that last longer</h2>
              <div className="mt-8 grid gap-8 sm:grid-cols-2 sm:gap-10">
                <Before when="Before" value="6.5 s" rows={seconds(65, "k")} dim />
                <Before when="After 4 weeks" value="8.1 s" rows={seconds(81, "g")} />
              </div>
              <p className="mt-8 text-[17px] leading-[1.45] text-ink/75">
                How long the tear film held between blinks, a tenth of a second per dot. The same study, with a 10-second
                blink exercise every 20 minutes.
              </p>
            </article>
          </div>
        </div>
      </section>

      <Ground color="cream" labelledBy="studies-title">
        <div className={wide}>
          <SplitHead id="studies-title" title="What the studies found">
            Peer-reviewed, published, and linked so you can read them.
          </SplitHead>
          <ol className="mt-12 lg:mt-16">
            {studies.map((study) => (
              <li key={study.href} className="grid gap-x-10 gap-y-6 border-t border-ink/20 py-9 lg:grid-cols-[minmax(0,1.72fr)_minmax(0,1fr)] lg:py-11">
                <div>
                  <p className="display max-w-[27em] text-[clamp(25px,2.15vw,34px)] leading-[1.16] tracking-[-0.03em] text-pretty">{study.finding}</p>
                  <p className="mt-5 flex flex-wrap items-center gap-x-5 gap-y-1 text-[16.5px] text-ink/75">
                    <span>
                      {study.authors}, {study.year}
                    </span>
                    <span>{study.journal}</span>
                    {study.detail && <span>{study.detail}</span>}
                    <a
                      href={study.href}
                      target="_blank"
                      rel="noreferrer"
                      className="inline-flex min-h-9 items-center gap-1 text-ink underline decoration-ink/35 underline-offset-[5px] transition-colors hover:decoration-ink"
                    >
                      {study.linkLabel}
                      <Icon icon={ArrowUpRight01Icon} size={16} />
                      <span className="sr-only">(opens in a new tab)</span>
                    </a>
                  </p>
                </div>
                <div className="max-lg:order-first lg:pt-1">
                  <p className="display text-[clamp(44px,4vw,64px)] leading-none tracking-[-0.03em]">{study.number}</p>
                  <p className="mt-3 max-w-[18em] text-[17px] leading-[1.4] text-ink/75">{study.label}</p>
                </div>
              </li>
            ))}
          </ol>
          <p className="border-t border-ink/20 pt-9 text-[clamp(18px,1.4vw,21px)] leading-[1.45] lg:max-w-[40em]">
            Eyezen is a habit tool, not a medical device. If your eyes hurt or your vision changes, see an optometrist.
          </p>
        </div>
      </Ground>

      <Closing />
    </Page>
  );
}
