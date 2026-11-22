import { Exercises } from "@/components/sections/exercises";
import { Facts } from "@/components/sections/facts";
import { FAQ } from "@/components/sections/faq";
import { Features } from "@/components/sections/features";
import { FinalCTA } from "@/components/sections/final-cta";
import { Footer } from "@/components/sections/footer";
import { Hero } from "@/components/sections/hero";
import { Insights } from "@/components/sections/insights";
import { Navbar } from "@/components/sections/navbar";
import { OpenSource } from "@/components/sections/open-source";
import { Privacy } from "@/components/sections/privacy";
import { Science } from "@/components/sections/science";
import { ShareCard } from "@/components/sections/share-card";
import { SmartPause } from "@/components/sections/smart-pause";

export default function Home() {
  return (
    <>
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-[60] focus:rounded-[8px] focus:bg-surface focus:px-3 focus:py-2 focus:text-[14px] focus:shadow-float"
      >
        Skip to content
      </a>
      <Navbar />
      <main id="main" className="overflow-x-clip">
        <div id="top" />
        <Hero />
        <Facts />
        <Features />
        <Exercises />
        <Insights />
        <ShareCard />
        <SmartPause />
        <Science />
        <Privacy />
        <OpenSource />
        <FAQ />
        <FinalCTA />
      </main>
      <Footer />
    </>
  );
}
