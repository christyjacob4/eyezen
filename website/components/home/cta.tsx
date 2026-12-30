import { ArrowDown02Icon, ArrowRight02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

const tones = {
  ink: "bg-ink text-cream hover:bg-[#2c3a33]",
  sky: "bg-sky text-ink hover:bg-pale",
  leaf: "bg-leaf text-ink hover:bg-[#3fc777]",
  line: "text-ink ring-1 ring-ink ring-inset hover:bg-ink hover:text-cream",
};

export type Tone = keyof typeof tones;

const base =
  "inline-flex min-h-[52px] items-center gap-5 rounded-[7px] px-6 py-3 text-[18px] leading-tight whitespace-nowrap transition-colors duration-150";

/** The page's buttons: flat blocks with an arrow that says where they go, down for a download. */
export function Cta({
  href,
  tone = "ink",
  download = false,
  wide = false,
  className,
  children,
}: {
  href: string;
  tone?: Tone;
  download?: boolean;
  /** Fills its box, with the arrow at the far end. */
  wide?: boolean;
  className?: string;
  children: React.ReactNode;
}) {
  return (
    <a href={href} className={cn(base, "group", tones[tone], wide && "flex w-full justify-between", className)}>
      {children}
      <Icon
        icon={download ? ArrowDown02Icon : ArrowRight02Icon}
        size={21}
        strokeWidth={1.6}
        className={cn(
          "transition-transform duration-200 ease-out motion-reduce:transition-none",
          download ? "group-hover:translate-y-0.5" : "group-hover:translate-x-0.5",
        )}
      />
    </a>
  );
}

export function DownloadCta({ tone, wide, className, children = "Download for Mac" }: { tone?: Tone; wide?: boolean; className?: string; children?: React.ReactNode }) {
  return (
    <Cta href={site.dmg} download tone={tone} wide={wide} className={className}>
      {children}
    </Cta>
  );
}

/** Buys Eyezen Pro, or says it's on its way when the build has no checkout. */
export function BuyCta({ tone = "leaf", wide, className }: { tone?: Tone; wide?: boolean; className?: string }) {
  if (site.pro.checkout) {
    return (
      <Cta href={site.pro.checkout} tone={tone} wide={wide} className={className}>
        Buy Eyezen Pro
      </Cta>
    );
  }
  return (
    <button type="button" disabled className={cn(base, "bg-current/12", wide && "flex w-full", className)}>
      <span className="opacity-80">Available soon</span>
    </button>
  );
}
