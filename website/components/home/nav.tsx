"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { ArrowDown02Icon, Cancel01Icon, Menu01Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { navLinks, site } from "@/lib/site";
import { cn } from "@/lib/utils";
import { Wordmark } from "./mark";

/** A floating ink bar that stays with you. On a phone, its links open below it. */
export function Nav() {
  const [open, setOpen] = useState(false);
  const bar = useRef<HTMLElement>(null);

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
    <header className="pointer-events-none fixed inset-x-0 top-3 z-50 flex justify-center px-3 sm:top-6">
      <nav
        ref={bar}
        aria-label="Main"
        className="pointer-events-auto w-full max-w-[420px] rounded-[10px] bg-ink text-cream shadow-[0_0_0_1px_rgb(255_249_236/0.1)] md:w-auto md:max-w-none"
      >
        <div className="flex items-center gap-1 p-2 pl-2.5">
          <Link href="/#top" className="mr-auto rounded-[5px] md:mr-5" aria-label="Eyezen home">
            <Wordmark />
          </Link>
          <ul className="hidden items-center md:flex">
            {navLinks.map((link) => (
              <li key={link.href}>
                <Link href={link.href} className="block rounded-[6px] px-4 py-2.5 text-[16.5px] text-cream/85 transition-colors hover:text-cream">
                  {link.label}
                </Link>
              </li>
            ))}
          </ul>
          <a
            href={site.dmg}
            className="ml-2 inline-flex h-[46px] items-center gap-2.5 rounded-[6px] bg-sky px-4 text-[16.5px] text-ink transition-colors hover:bg-pale md:ml-4"
          >
            Download
            <Icon icon={ArrowDown02Icon} size={19} strokeWidth={1.6} />
          </a>
          <button
            type="button"
            className="grid size-[46px] place-items-center rounded-[6px] md:hidden"
            aria-expanded={open}
            aria-controls="nav-links"
            aria-label={open ? "Close menu" : "Open menu"}
            onClick={() => setOpen((v) => !v)}
          >
            <Icon icon={open ? Cancel01Icon : Menu01Icon} size={22} />
          </button>
        </div>
        <ul id="nav-links" className={cn("border-t border-cream/15 px-3 py-2 md:hidden", !open && "hidden")}>
          {navLinks.map((link) => (
            <li key={link.href}>
              <Link href={link.href} onClick={() => setOpen(false)} className="display block py-2.5 text-[28px] leading-tight tracking-[-0.03em]">
                {link.label}
              </Link>
            </li>
          ))}
        </ul>
      </nav>
    </header>
  );
}
