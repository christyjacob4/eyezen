import { Logo } from "@/components/ui/logo";
import { container } from "@/components/ui/section";
import { navLinks, site } from "@/lib/site";

const projectLinks = [
  { href: site.releases, label: "Releases" },
  { href: site.issues, label: "Report an issue" },
];

/** Pages other than "/" pass `base="/"` so the section links lead back to the homepage. */
export function Footer({ base = "" }: { base?: "" | "/" }) {
  const productLinks = [
    ...navLinks.map((link) => ({ href: `${base}${link.href}`, label: link.label })),
    { href: "/pro", label: "Eyezen Pro" },
  ];

  return (
    <footer className="border-t border-border">
      <div className={`${container} grid grid-cols-2 gap-10 py-14 sm:grid-cols-[minmax(0,2fr)_minmax(0,1fr)_minmax(0,1fr)]`}>
        <div className="col-span-2 sm:col-span-1">
          <Logo />
          <p className="mt-4 max-w-[34ch] text-[14px] leading-relaxed text-muted-foreground">
            The calm focus companion for your Mac. Free to use and private by design.
          </p>
        </div>
        <nav aria-label="Product">
          <h2 className="text-[13px] text-muted-foreground">Product</h2>
          <ul className="mt-4 space-y-2.5">
            {productLinks.map((link) => (
              <li key={link.href}>
                <a href={link.href} className="text-[14px] text-foreground hover:text-primary-ink">
                  {link.label}
                </a>
              </li>
            ))}
          </ul>
        </nav>
        <nav aria-label="Project">
          <h2 className="text-[13px] text-muted-foreground">Project</h2>
          <ul className="mt-4 space-y-2.5">
            {projectLinks.map((link) => (
              <li key={link.href}>
                <a href={link.href} target="_blank" rel="noreferrer" className="text-[14px] text-foreground hover:text-primary-ink">
                  {link.label}
                </a>
              </li>
            ))}
          </ul>
        </nav>
      </div>
      <div className="border-t border-border">
        <p className={`${container} py-6 text-[13px] text-muted-foreground`}>
          © 2025–2026 Christy Jacob. Requires {site.requirement}.
        </p>
      </div>
    </footer>
  );
}
