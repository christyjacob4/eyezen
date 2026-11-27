import type { Metadata, ResolvingMetadata } from "next";
import { FAQ } from "@/components/sections/faq";
import { Footer } from "@/components/sections/footer";
import { Navbar } from "@/components/sections/navbar";
import { Pricing } from "@/components/sections/pricing";
import { ProFeatures } from "@/components/sections/pro-features";
import { ProHero } from "@/components/sections/pro-hero";
import { ProSteps } from "@/components/sections/pro-steps";
import { proFaqs } from "@/lib/pro";
import { site } from "@/lib/site";

// The Mac app's "Buy Eyezen Pro" button opens this page in release builds.

const title = `Eyezen Pro: ${site.pro.price} once, every update included`;
const description = `Eyezen Pro adds activity insights, your own break screen, schedules and automation, and your full history to Eyezen. ${site.pro.price} once, with every future update included and a free week with every download.`;

export async function generateMetadata(_props: unknown, parent: ResolvingMetadata): Promise<Metadata> {
  // Setting openGraph and twitter here replaces the root's, so carry over its social image.
  const { openGraph, twitter } = await parent;
  return {
    title,
    description,
    alternates: { canonical: "/pro" },
    openGraph: {
      type: "website",
      siteName: site.name,
      title,
      description,
      url: "/pro",
      images: openGraph?.images,
    },
    twitter: {
      card: "summary_large_image",
      title,
      description,
      images: twitter?.images,
    },
  };
}

export default function ProPage() {
  return (
    <>
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-[60] focus:rounded-[8px] focus:bg-surface focus:px-3 focus:py-2 focus:text-[14px] focus:shadow-float"
      >
        Skip to content
      </a>
      <Navbar base="/" />
      <main id="main" className="overflow-x-clip">
        <ProHero />
        <ProFeatures />
        <ProSteps />
        <Pricing
          title="Everything in Free stays free"
          description="Pro adds to the free app and never takes anything away from it. Here's what each one includes."
          showProLink={false}
        />
        <FAQ items={proFaqs} />
      </main>
      <Footer base="/" />
    </>
  );
}
