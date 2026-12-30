"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { ArrowDown02Icon, Cancel01Icon, Menu01Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { navLinks, site } from "@/lib/site";
import { cn } from "@/lib/utils";
import { Wordmark } from "./mark";

/** Where the bar is: at the top of the page, out of the way while you read down, or back because you scrolled up. */
function useBar() {
  const [state, setState] = useState<"top" | "away" | "back">("top");
  useEffect(() => {
    let last = scrollY;
    const onScroll = () => {
      const y = scrollY;
      if (y < 24) setState("top");
      else if (y > last + 6) setState("away");
      else if (y < last - 6) setState("back");
      if (Math.abs(y - last) > 6 || y < 24) last = y;
    };
    window.addEventListener("scroll", onScroll, { passive: true });
    onScroll();
    return () => window.removeEventListener("scroll", onScroll);
  }, []);
  return state;
}

/**
 * The bar across the top: no edge of its own over the page's first section, on
 * the page's own margins. It leaves while you read and comes back, on a solid
 * ground, when you scroll up. `dark` is for pages that open on ink.
 */
export function Nav({ dark = false }: { dark?: boolean }) {
  const state = useBar();
  const [open, setOpen] = useState(false);
  const bar = useRef<HTMLElement>(null);
  const atTop = state === "top";

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && setOpen(false);
    const onPress = (e: PointerEvent) => !bar.current?.contains(e.target as Node) && setOpen(false);
    window.addEventListener("keydown", onKey);
    window.addEventListener("pointerdown", onPress);
    return () => {
      window.removeEventListener("keydown", onKey);
      window.removeEventListener("pointerdown", onPress);
    };
  }, [open]);

  return (
    <header
      ref={bar}
      className={cn(
        "fixed inset-x-0 top-0 z-50 transition-[translate,background-color] duration-300 ease-out has-[:focus-visible]:translate-y-0",
        dark ? "text-cream" : "text-ink",
        atTop && !open ? "bg-transparent" : dark ? "bg-ink" : "bg-cream",
        state === "away" && !open && "-translate-y-full",
        !atTop && "shadow-[0_1px_0_--alpha(currentColor/14%)]",
      )}
    >
      <nav aria-label="Main" className={cn("grid grid-cols-[1fr_auto] items-center px-5 sm:px-8 md:grid-cols-[1fr_auto_1fr] lg:px-[3.4vw]", atTop ? "h-[88px]" : "h-[72px]")}>
        <Link href="/#top" prefetch={false} className="justify-self-start rounded-[5px]" aria-label="Eyezen home">
          <Wordmark />
        </Link>
        <ul className="hidden items-center gap-9 md:flex lg:gap-11">
          {navLinks.map((link) => (
            <li key={link.href}>
              <Link href={link.href} prefetch={link.href.startsWith("/#") ? false : undefined} className="block py-2 text-[17px] opacity-80 transition-opacity hover:opacity-100">
                {link.label}
              </Link>
            </li>
          ))}
        </ul>
        <div className="flex items-center justify-self-end">
          <a
            href={site.dmg}
            className={cn(
              "inline-flex h-[44px] items-center gap-3.5 rounded-[7px] px-[18px] text-[17px] ring-1 transition-colors ring-inset max-sm:hidden",
              dark ? "ring-cream/40 hover:bg-cream hover:text-ink" : "ring-ink/45 hover:bg-ink hover:text-cream",
            )}
          >
            Download
            <Icon icon={ArrowDown02Icon} size={18} strokeWidth={1.6} />
          </a>
          <button
            type="button"
            className="-mr-2.5 grid size-11 place-items-center md:hidden"
            aria-expanded={open}
            aria-controls="nav-links"
            aria-label={open ? "Close menu" : "Open menu"}
            onClick={() => setOpen((v) => !v)}
          >
            <Icon icon={open ? Cancel01Icon : Menu01Icon} size={23} />
          </button>
        </div>
      </nav>
      <ul id="nav-links" className={cn("border-t border-current/20 px-5 pt-2 pb-6 md:hidden", !open && "hidden")}>
        {[...navLinks, { href: site.dmg, label: "Download" }].map((link) => (
          <li key={link.href}>
            <Link href={link.href} onClick={() => setOpen(false)} className="display block py-2 text-[32px] leading-tight tracking-[-0.03em]">
              {link.label}
            </Link>
          </li>
        ))}
      </ul>
    </header>
  );
}
