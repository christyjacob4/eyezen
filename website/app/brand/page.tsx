import type { Metadata } from "next";
import Link from "next/link";
import { AppIconArt } from "@/components/brand/art";
import { DirectionBoard, scopeAttrs } from "@/components/brand/board";
import { LogoGallery, PaletteGallery, SmallSizes, TypeGallery } from "@/components/brand/gallery";
import { Logo } from "@/components/ui/logo";
import { directionById, directions, fonts, palettes } from "@/lib/brand/directions";
import { logos } from "@/lib/brand/logos";

export const metadata: Metadata = {
  title: "Brand options · Eyezen",
  description: "Logos, colour, type and presets Eyezen could use.",
  robots: { index: false, follow: false },
};

const proposals = directions.filter((d) => d.id !== "current");
const today = directionById("current");

function Section({ id, title, intro, children }: { id: string; title: string; intro: string; children: React.ReactNode }) {
  return (
    <section id={id} className="scroll-mt-6 border-t border-border" aria-labelledby={`${id}-title`}>
      <div className="mx-auto max-w-[1240px] px-4 py-16 sm:px-8 sm:py-24">
        <h2 id={`${id}-title`} className="text-[clamp(32px,4vw,48px)] leading-none font-medium tracking-[-0.04em]">
          {title}
        </h2>
        <p className="mt-4 max-w-[62ch] text-[15.5px] leading-relaxed text-muted-foreground">{intro}</p>
        <div className="mt-10">{children}</div>
      </div>
    </section>
  );
}

export default function BrandPage() {
  return (
    <main className="min-h-dvh bg-background text-foreground">
      <header className="mx-auto flex max-w-[1240px] items-center justify-between px-4 pt-6 sm:px-8">
        <Link href="/" className="rounded-[8px] focus-visible:ring-2 focus-visible:ring-ring focus-visible:outline-none">
          <Logo />
        </Link>
        <Link href="/" className="text-[13.5px] text-muted-foreground hover:text-foreground">
          Back to the site
        </Link>
      </header>

      <section className="mx-auto max-w-[1240px] px-4 pt-16 pb-12 sm:px-8 sm:pt-24">
        <h1 className="max-w-[16ch] text-[clamp(44px,7vw,88px)] leading-[0.95] font-medium tracking-[-0.045em]">
          Ways Eyezen could look
        </h1>
        <p className="mt-6 max-w-[62ch] text-[17px] leading-relaxed text-muted-foreground">
          {logos.length - 1} logos, {palettes.length} palettes and {fonts.length} typefaces, and {proposals.length} presets that put them
          together. Pick anything here or in the brand lab in the corner and this page changes with it. The site itself has its own fixed look.
        </p>
        <nav aria-label="On this page" className="mt-8 flex flex-wrap gap-2 text-[13.5px]">
          {[
            ["#logos", "Logos"],
            ["#colour", "Colour"],
            ["#type", "Type"],
            ["#presets", "Presets"],
            ["#small-sizes", "Small sizes"],
          ].map(([href, label]) => (
            <a
              key={href}
              href={href}
              className="rounded-full border border-border px-3.5 py-1.5 text-foreground hover:bg-surface-2 focus-visible:ring-2 focus-visible:ring-ring focus-visible:outline-none"
            >
              {label}
            </a>
          ))}
        </nav>
      </section>

      <Section
        id="logos"
        title="Logos"
        intro="Each logo as a macOS app icon in the default and dark looks, as a flat mark beside the name, and at the sizes it's really seen. The icons take their colours from the palette you've picked, so switch palettes to see every logo in it."
      >
        <LogoGallery />
      </Section>

      <Section
        id="colour"
        title="Colour"
        intro="Each palette retints this page, light and dark: paper, surfaces, ink, the accent and a supporting colour for illustrations. The previews use the logo you've picked."
      >
        <PaletteGallery />
      </Section>

      <Section
        id="type"
        title="Type"
        intro="Headlines, text and numbers are set independently. Numbers covers the timer and every statistic, so it's worth picking a monospace whose digits you like."
      >
        <TypeGallery />
      </Section>

      <section id="presets" className="scroll-mt-6 border-t border-border" aria-labelledby="presets-title">
        <div className="mx-auto max-w-[1240px] px-4 pt-16 sm:px-8 sm:pt-24">
          <h2 id="presets-title" className="text-[clamp(32px,4vw,48px)] leading-none font-medium tracking-[-0.04em]">
            Presets
          </h2>
          <p className="mt-4 max-w-[62ch] text-[15.5px] leading-relaxed text-muted-foreground">
            Complete identities, each with an app icon, mark, colour, type, a share card and how it sits in the menu bar, the notch and the
            Dock. Each board is set in its own preset whatever you&apos;ve picked.
          </p>
          <nav aria-label="Presets" className="mt-10 grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-5">
            {[...proposals, today].map((d) => (
              <a
                key={d.id}
                href={`#${d.id}`}
                {...scopeAttrs(d)}
                className="group grid gap-3 rounded-[18px] border border-border bg-surface p-4 transition-colors hover:border-border-strong focus-visible:ring-2 focus-visible:ring-ring focus-visible:outline-none"
              >
                <AppIconArt id={d.icon} size={64} />
                <span>
                  <span className="block text-[15px] font-medium text-foreground">{d.name}</span>
                  <span className="mt-0.5 block text-[12.5px] leading-snug text-muted-foreground">{d.idea}</span>
                </span>
              </a>
            ))}
          </nav>
        </div>
        {proposals.map((d) => (
          <div key={d.id} className="mt-16 border-t border-border sm:mt-24">
            <DirectionBoard d={d} />
          </div>
        ))}
        <div className="border-t border-border">
          <DirectionBoard d={today} />
        </div>
      </section>

      <Section
        id="small-sizes"
        title="Small sizes"
        intro="Where icons are actually seen: Finder lists at 16, the Dock at 32 to 64, the favicon, and the menu bar item at text size on light and dark bars."
      >
        <SmallSizes />
      </Section>
    </main>
  );
}
