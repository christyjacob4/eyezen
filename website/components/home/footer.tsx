import Link from "next/link";
import { DotPicture } from "@/components/dots/dot-picture";
import wordmark from "@/lib/dots/pictures/wordmark.json";
import { site } from "@/lib/site";
import { wide } from "./layout";
import { Wordmark } from "./mark";

const columns = [
  {
    title: "App",
    links: [
      { href: "/#how", label: "How it works" },
      { href: "/#tour", label: "Features" },
      { href: "/#exercises", label: "Exercises" },
      { href: "/#pricing", label: "Pricing" },
      { href: "/pro", label: "Eyezen Pro" },
    ],
  },
  {
    title: "Good to know",
    links: [
      { href: "/research", label: "Research" },
      { href: "/#privacy", label: "Privacy" },
      { href: "/#faq", label: "FAQ" },
      { href: `mailto:${site.support}`, label: "Contact" },
    ],
  },
  {
    title: "GitHub",
    links: [
      { href: site.releases, label: "Releases" },
      { href: site.issues, label: "Report an issue" },
    ],
  },
];

const legal = [
  { href: "/terms-of-service", label: "Terms of Service" },
  { href: "/privacy-policy", label: "Privacy Policy" },
  { href: "/refund-policy", label: "Refund Policy" },
];

export function Footer() {
  return (
    <footer className="bg-ink text-cream">
      <div className={`${wide} pt-20 pb-10 lg:pt-24`}>
        <div className="grid gap-x-10 gap-y-12 lg:grid-cols-[minmax(0,1.72fr)_minmax(0,1.1fr)]">
          <div>
            <Wordmark />
            <p className="mt-4 text-[18px] text-cream/72">Tells you when to look up.</p>
          </div>
          <div className="grid grid-cols-2 gap-x-6 gap-y-10 sm:grid-cols-3">
            {columns.map((column) => (
              <nav key={column.title} aria-label={column.title}>
                <h2 className="text-[17px]">{column.title}</h2>
                <ul className="mt-3">
                  {column.links.map((link) => (
                    <li key={link.href}>
                      <Link href={link.href} className="inline-flex min-h-9 items-center text-[16.5px] text-cream/72 transition-colors hover:text-cream">
                        {link.label}
                      </Link>
                    </li>
                  ))}
                </ul>
              </nav>
            ))}
          </div>
        </div>
        <DotPicture rows={wordmark.rows} size={0.82} className="mt-16 lg:mt-20" />
        <div className="mt-12 flex flex-wrap items-center gap-x-8 gap-y-2 text-[16px] text-cream/72">
          <p className="mr-auto">© 2025–2026 Christy Jacob</p>
          {legal.map((link) => (
            <Link key={link.href} href={link.href} className="inline-flex min-h-9 items-center transition-colors hover:text-cream">
              {link.label}
            </Link>
          ))}
        </div>
      </div>
    </footer>
  );
}
