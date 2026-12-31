import type { Metadata, ResolvingMetadata } from "next";
import { DotPicture, Halftone } from "@/components/dots/dot-picture";
import { Closing } from "@/components/home/closing";
import { CopyCommand } from "@/components/home/copy-command";
import { BuyCta } from "@/components/home/cta";
import { Faq } from "@/components/home/lazy-sections";
import { CenterHead, Ground, SplitHead, wide } from "@/components/home/layout";
import { Page } from "@/components/home/page-shell";
import { Pricing } from "@/components/home/pricing";
import { ProSettings } from "@/components/replicas/pro-settings";
import { ProductScope } from "@/components/replicas/product-scope";
import { inked, proIcons } from "@/lib/dots/pro-icons";
import { proFaqs, proFeatures } from "@/lib/pro";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

// The Mac app's "Buy Eyezen Pro" button opens this page in release builds.

const title = `Eyezen Pro: ${site.pro.price} once, every update included`;
const description = `Eyezen Pro adds activity insights, your own break screen, schedules and automation, and your full history to Eyezen. ${site.pro.price} once, with every future update included and a free week to try it.`;

export async function generateMetadata(_props: unknown, parent: ResolvingMetadata): Promise<Metadata> {
  // Setting openGraph and twitter here replaces the root's, so carry over its social image.
  const { openGraph, twitter } = await parent;
  return {
    title,
    description,
    alternates: { canonical: "/pro" },
    openGraph: { type: "website", siteName: site.name, title, description, url: "/pro", images: openGraph?.images },
    twitter: { card: "summary_large_image", title, description, images: twitter?.images },
  };
}

const looks = [
  { card: "bg-leaf text-ink", ink: "k", accent: "y" },
  { card: "bg-sky text-ink", ink: "k", accent: "g" },
  { card: "bg-cream text-ink", ink: "k", accent: "y" },
  { card: "bg-pale text-ink", ink: "k", accent: "g" },
  { card: "bg-leaf text-ink", ink: "k", accent: "y" },
];

const steps = [
  {
    title: "Install Eyezen",
    text: "Paste the install line in Terminal. Your first week includes Pro, with everything unlocked.",
  },
  {
    title: "Buy Eyezen Pro",
    text: `Pay ${site.pro.price} once at checkout. Your license key arrives by email right after, from Dodo Payments with your receipt.`,
  },
  {
    title: "Paste your key",
    text: "In Eyezen, open Settings › Eyezen Pro and paste the key. Pro unlocks, with every future update included.",
  },
];

export default function ProPage() {
  return (
    <Page>
      <section aria-labelledby="pro-title" className="relative overflow-hidden bg-sky text-ink">
        <Halftone cols={150} rows={22} fade={18} ink="g" className="absolute inset-x-0 bottom-0 h-[210px] w-full" />
        <div className={cn(wide, "relative grid items-end gap-x-12 pt-[132px] sm:pt-[168px] lg:grid-cols-[minmax(0,1.1fr)_minmax(0,0.9fr)]")}>
          <div className="pb-14 lg:self-start lg:pb-[250px]">
            <h1 id="pro-title" className="display text-[clamp(46px,5.6vw,94px)] leading-[0.96]">
              See where your time&nbsp;goes
            </h1>
            <p className="mt-6 max-w-[30em] text-[clamp(18px,1.4vw,22px)] leading-[1.42] text-ink/80 text-pretty">
              Eyezen Pro adds activity insights, your own break screen, schedules and automation, and your full history. It&rsquo;s{" "}
              {site.pro.price}, once, with every future update included.
            </p>
            <div className="mt-8 flex flex-wrap gap-3">
              {site.pro.checkout ? <BuyCta tone="ink" /> : <BuyCta />}
              <CopyCommand tone="line" />
            </div>
            <p className="mt-3.5 text-[16px] text-ink/80">Your first week is free. Paste the line in Terminal to start it.</p>
          </div>
          <figure className="mx-auto w-full max-w-[540px] self-end">
            <figcaption className="sr-only">Settings › Eyezen Pro in the app, where you paste your key.</figcaption>
            <ProductScope>
              <ProSettings className="rounded-b-none border-b-0" />
            </ProductScope>
          </figure>
        </div>
      </section>

      <Ground color="ink" labelledBy="pro-features-title">
        <div className={wide}>
          <SplitHead id="pro-features-title" title="What Pro adds">
            Five additions to an app that’s already good for free.
          </SplitHead>
          <ul className="mt-12 grid gap-4 lg:mt-16 lg:grid-cols-6 lg:gap-6">
            {proFeatures.map((feature, i) => (
              <li key={feature.title} className={cn("flex flex-col rounded-[10px] p-6 sm:p-8", looks[i].card, i < 2 ? "lg:col-span-3" : "lg:col-span-2")}>
                <DotPicture rows={inked(proIcons[i], looks[i].ink, looks[i].accent)} className="w-[150px]" />
                <h3 className="display mt-10 text-[clamp(28px,2.25vw,36px)] leading-[1.05] tracking-[-0.035em]">{feature.title}</h3>
                <p className="mt-3 max-w-[32em] text-[17px] leading-[1.42]">{feature.lead}</p>
                <ul className="mt-6 space-y-2.5 border-t border-ink/20 pt-6 text-[17px] leading-[1.4]">
                  {feature.details.map((detail) => (
                    <li key={detail} className="flex gap-3.5">
                      <span className="mt-[0.45em] size-[9px] shrink-0 rounded-full bg-ink" />
                      {detail}
                    </li>
                  ))}
                </ul>
              </li>
            ))}
          </ul>
        </div>
      </Ground>

      <Ground color="leaf" labelledBy="pro-steps-title">
        <div className={wide}>
          <CenterHead id="pro-steps-title" title="Yours in three steps">
            Your first week includes Pro. To keep it, buy it once and paste in the key you get by email.
          </CenterHead>
          <ol className="mt-12 grid gap-4 md:grid-cols-3 lg:mt-16 lg:gap-6">
            {steps.map((step) => (
              <li key={step.title} className="rounded-[10px] bg-cream p-6 lg:p-8">
                <h3 className="display text-[clamp(28px,2.25vw,36px)] leading-[1.05] tracking-[-0.035em]">{step.title}</h3>
                <p className="mt-3 text-[17px] leading-[1.45] text-ink/78">{step.text}</p>
              </li>
            ))}
          </ol>
        </div>
      </Ground>

      <Pricing
        title="Everything in Free stays free"
        text="Pro adds to the free app and never takes anything away from it. Here’s what each one includes."
        linkToPro={false}
      />
      <Faq items={proFaqs} title="Before you buy" />
      <Closing aboutPro={false} />
    </Page>
  );
}
