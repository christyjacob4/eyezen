import { Navbar } from "@/components/sections/navbar";
import { Hero } from "@/components/sections/hero";
import { Features } from "@/components/sections/features";
import { HowItWorks } from "@/components/sections/how-it-works";
import { Workflow } from "@/components/sections/workflow";
import { OpenSource, Pricing } from "@/components/sections/open-source-pricing";
import { Testimonials, FAQ, FinalCTA, Footer } from "@/components/sections/footer-group";

export default function Home() {
  return (
    <main className="min-h-screen bg-background text-foreground overflow-x-hidden">
      <Navbar />
      <Hero />
      <Features />
      <HowItWorks />
      <Workflow />
      <OpenSource />
      <Pricing />
      <Testimonials />
      <FAQ />
      <FinalCTA />
      <Footer />
    </main>
  );
}
