"use client";

import { Moon02Icon, Sun03Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { cn } from "@/lib/utils";

/**
 * Flips between light and dark and remembers the choice. The initial theme is
 * applied by the inline script in the root layout, so both icons are rendered
 * and CSS picks one; that keeps server and client markup identical.
 */
export function ThemeToggle({ className }: { className?: string }) {
  function toggle() {
    const root = document.documentElement;
    const dark = !root.classList.contains("dark");
    root.classList.toggle("dark", dark);
    root.style.colorScheme = dark ? "dark" : "light";
    try {
      localStorage.setItem("theme", dark ? "dark" : "light");
    } catch {
      // Storage can be blocked; the toggle still works for this visit.
    }
  }

  return (
    <button
      type="button"
      onClick={toggle}
      aria-label="Toggle dark mode"
      className={cn(
        "grid size-9 place-items-center rounded-[10px] text-muted-foreground transition-colors hover:bg-surface-2 hover:text-foreground pointer-coarse:size-11",
        className,
      )}
    >
      <Icon icon={Moon02Icon} size={17} className="dark:hidden" />
      <Icon icon={Sun03Icon} size={17} className="hidden dark:block" />
    </button>
  );
}
