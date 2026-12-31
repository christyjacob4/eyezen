import { site } from "@/lib/site";
import { wide } from "./layout";
import { Page } from "./page-shell";

/** A page of plain words: a title, the short version, then each part under its own heading. */
export function LegalPage({ title, updated, summary, children }: { title: string; updated: string; summary: React.ReactNode; children: React.ReactNode }) {
  return (
    <Page>
      <section aria-labelledby="legal-title" className="bg-sky pt-[132px] pb-16 text-ink sm:pt-[168px] lg:pb-20">
        <div className={wide}>
          <h1 id="legal-title" className="display text-[clamp(46px,5.6vw,94px)] leading-[0.96]">
            {title}
          </h1>
          <p className="mt-6 max-w-[34em] text-[clamp(18px,1.4vw,22px)] leading-[1.45] text-ink/85 text-pretty">{summary}</p>
          <p className="mt-6 text-[16px] text-ink/75">Last updated {updated}</p>
        </div>
      </section>
      <div className="bg-cream py-16 text-ink lg:py-24">
        <div className={wide}>
          {children}
          <Part title="Questions">
            <p>
              Write to <Mail />. A person reads it.
            </p>
          </Part>
        </div>
      </div>
    </Page>
  );
}

export function Part({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="grid gap-x-10 gap-y-4 border-t border-ink/20 py-9 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.72fr)] lg:py-11">
      <h2 className="display text-[clamp(27px,2.2vw,35px)] leading-[1.06] tracking-[-0.035em]">{title}</h2>
      <div className="max-w-[40em] space-y-4 text-[18px] leading-[1.55] text-ink/85 [&_a]:underline [&_a]:decoration-ink/40 [&_a]:underline-offset-[3px] [&_a:hover]:decoration-ink [&_ul]:list-disc [&_ul]:space-y-2 [&_ul]:pl-5">
        {children}
      </div>
    </section>
  );
}

export function Mail() {
  return <a href={`mailto:${site.support}`}>{site.support}</a>;
}
