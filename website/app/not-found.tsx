import type { Metadata } from "next";
import { DotPicture } from "@/components/dots/dot-picture";
import { Cta } from "@/components/home/cta";
import { wide } from "@/components/home/layout";
import { Page } from "@/components/home/page-shell";
import questionCat from "@/lib/dots/pictures/question-cat.json";

export const metadata: Metadata = {
  title: "Page not found · Eyezen",
};

/** Lit in cream here, as sky blue would vanish on the sky. */
const cat = questionCat.rows.map((row) => row.replaceAll("s", "c"));

export default function NotFound() {
  return (
    <Page>
      <section aria-labelledby="missing-title" className="bg-sky text-ink">
        <div className={`${wide} grid items-end gap-x-12 gap-y-14 pt-[140px] sm:pt-[170px] lg:min-h-[86svh] lg:grid-cols-[minmax(0,1.4fr)_minmax(0,0.6fr)]`}>
          <div className="lg:self-center lg:pb-24">
            <h1 id="missing-title" className="display text-[clamp(48px,6.4vw,108px)] leading-[0.96]">
              Nothing to look at here
            </h1>
            <p className="mt-6 max-w-[30em] text-[clamp(18px,1.4vw,22px)] leading-[1.42] text-ink/80">
              This page doesn&rsquo;t exist. Since you&rsquo;ve stopped anyway, give your eyes 30 seconds on something far away, then head back.
            </p>
            <Cta href="/" className="mt-8">
              Back to Eyezen
            </Cta>
          </div>
          <DotPicture rows={cat} className="mx-auto w-[200px] lg:w-[260px]" />
        </div>
      </section>
    </Page>
  );
}
