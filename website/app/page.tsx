import type { Viewport } from "next";
import { Closing } from "@/components/home/closing";
import { Exercises } from "@/components/home/exercises";
import { Hero } from "@/components/home/hero";
import { Faq, Tour } from "@/components/home/lazy-sections";
import { Manners } from "@/components/home/manners";
import { Page } from "@/components/home/page-shell";
import { Pricing } from "@/components/home/pricing";
import { Privacy } from "@/components/home/privacy";
import { Twenty } from "@/components/home/twenty";
import { Waits } from "@/components/home/waits";
import { questions } from "@/lib/faq";

/** The browser's own bar matches the hero. */
export const viewport: Viewport = { themeColor: "#17211c" };

export default function Home() {
  return (
    <Page dark>
      <Hero />
      <Twenty />
      <Tour />
      <Exercises />
      <Waits />
      <Manners />
      <Privacy />
      <Pricing />
      <Faq items={questions} />
      <Closing />
    </Page>
  );
}
