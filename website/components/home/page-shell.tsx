import { Footer } from "./footer";
import { Nav } from "./nav";

/** Every page of the site: the nav, the page, the footer. `dark` is for pages that open on ink. */
export function Page({ dark, children }: { dark?: boolean; children: React.ReactNode }) {
  return (
    <div className="site">
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-[60] focus:rounded-[7px] focus:bg-ink focus:px-4 focus:py-3 focus:text-[16px] focus:text-cream"
      >
        Skip to content
      </a>
      <Nav dark={dark} />
      <main id="main" className="overflow-x-clip">
        {children}
      </main>
      <Footer />
    </div>
  );
}
