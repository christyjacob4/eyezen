"use client";

import { useEffect, useState } from "react";
import { Cancel01Icon, Menu01Icon } from "@hugeicons/core-free-icons";
import { ThemeToggle } from "@/components/theme-toggle";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { Logo } from "@/components/ui/logo";
import { container } from "@/components/ui/section";
import { navLinks, site } from "@/lib/site";
import { cn } from "@/lib/utils";

/**
 * The site header. Its links point at sections of the homepage, so pages other
 * than "/" pass `base="/"` to send them there.
 */
export function Navbar({ base = "" }: { base?: "" | "/" }) {
  const [scrolled, setScrolled] = useState(false);
  const [open, setOpen] = useState(false);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 8);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  // While the phone menu is open: Escape closes it, the page behind stays put, and widening
  // the window past the breakpoint (where the menu doesn't exist) closes it too.
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && setOpen(false);
    const desktop = window.matchMedia("(min-width: 768px)");
    const onWiden = () => desktop.matches && setOpen(false);
    const root = document.documentElement;
    const overflow = root.style.overflow;
    root.style.overflow = "hidden";
    window.addEventListener("keydown", onKey);
    desktop.addEventListener("change", onWiden);
    return () => {
      root.style.overflow = overflow;
      window.removeEventListener("keydown", onKey);
      desktop.removeEventListener("change", onWiden);
    };
  }, [open]);

  return (
    <>
      <header
        className={cn(
          "fixed inset-x-0 top-0 z-50 border-b transition-[background-color,border-color] duration-200",
          // Solid while the menu is open, so the page can't show through the links.
          open
            ? "border-border bg-background"
            : scrolled
              ? "border-border bg-background/80 backdrop-blur-xl backdrop-saturate-150"
              : "border-transparent bg-transparent",
        )}
      >
        <div className={cn(container, "flex h-16 items-center justify-between gap-6")}>
          <a href={`${base}#top`} className="rounded-md" aria-label="Eyezen home">
            <Logo />
          </a>

          <nav aria-label="Main" className="hidden md:block">
            <ul className="flex items-center gap-1">
              {navLinks.map((link) => (
                <li key={link.href}>
                  <a
                    href={`${base}${link.href}`}
                    className="rounded-[8px] px-3 py-2 text-[14px] text-muted-foreground transition-colors hover:text-foreground"
                  >
                    {link.label}
                  </a>
                </li>
              ))}
            </ul>
          </nav>

          <div className="flex items-center gap-1">
            <ThemeToggle />
            <Button asChild size="sm" className="ml-2 hidden sm:inline-flex">
              <a href={site.dmg}>Download</a>
            </Button>
            <button
              type="button"
              className="grid size-11 place-items-center rounded-[10px] text-foreground transition-colors hover:bg-surface-2 md:hidden"
              aria-expanded={open}
              aria-controls="mobile-nav"
              aria-label={open ? "Close menu" : "Open menu"}
              onClick={() => setOpen((v) => !v)}
            >
              <Icon icon={open ? Cancel01Icon : Menu01Icon} size={20} />
            </button>
          </div>
        </div>

        {open && (
          <nav
            id="mobile-nav"
            aria-label="Mobile"
            className="border-t border-border duration-200 ease-out animate-in fade-in slide-in-from-top-1 md:hidden"
          >
            <ul className={cn(container, "flex flex-col py-3")}>
              {navLinks.map((link) => (
                <li key={link.href}>
                  <a
                    href={`${base}${link.href}`}
                    onClick={() => setOpen(false)}
                    className="block rounded-[8px] py-3 text-[16px] text-foreground"
                  >
                    {link.label}
                  </a>
                </li>
              ))}
              <li className="mt-2 flex pb-2">
                <Button asChild className="flex-1">
                  <a href={site.dmg}>Download for Mac</a>
                </Button>
              </li>
            </ul>
          </nav>
        )}
      </header>
      {open && (
        // Dims the page under the menu; tapping it closes the menu.
        <div
          aria-hidden
          onClick={() => setOpen(false)}
          className="fixed inset-0 z-40 bg-foreground/25 duration-200 animate-in fade-in md:hidden dark:bg-black/60"
        />
      )}
    </>
  );
}
