import { site } from "@/lib/site";
import { wide } from "./layout";
import { Page } from "./page-shell";

/** A policy: its title, then each numbered part under its own heading. */
export function LegalPage({ title, updated, children }: { title: string; updated: string; children: React.ReactNode }) {
  return (
    <Page>
      <section aria-labelledby="legal-title" className="bg-sky pt-[132px] pb-16 text-ink sm:pt-[168px] lg:pb-20">
        <div className={wide}>
          <h1 id="legal-title" className="display text-[clamp(46px,5.6vw,94px)] leading-[0.96]">
            {title}
          </h1>
          <p className="mt-6 text-[17px] text-ink/80">Last updated: {updated}</p>
        </div>
      </section>
      <div className="bg-cream py-12 text-ink lg:py-16">
        <div className={wide}>{children}</div>
      </div>
    </Page>
  );
}

export function Part({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="grid gap-x-10 gap-y-4 border-ink/20 py-9 not-first:border-t lg:grid-cols-[minmax(0,1fr)_minmax(0,1.72fr)] lg:py-11">
      <h2 className="display text-[clamp(27px,2.2vw,35px)] leading-[1.06] tracking-[-0.035em]">{title}</h2>
      <div className="max-w-[40em] space-y-4 text-[18px] leading-[1.55] text-ink/85 [&_a]:underline [&_a]:decoration-ink/40 [&_a]:underline-offset-[3px] [&_a:hover]:decoration-ink">
        {children}
      </div>
    </section>
  );
}

export function Mail() {
  return <a href={`mailto:${site.support}`}>{site.support}</a>;
}
