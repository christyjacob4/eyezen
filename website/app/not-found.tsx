import type { Metadata } from "next";
import Link from "next/link";
import { ProgressRing } from "@/components/replicas/progress-ring";
import { Button } from "@/components/ui/button";
import { Logo } from "@/components/ui/logo";

export const metadata: Metadata = {
  title: "Page not found · Eyezen",
};

export default function NotFound() {
  return (
    <main className="flex min-h-dvh flex-col items-center justify-center px-6 py-16 text-center">
      <Link href="/" aria-label="Eyezen home" className="rounded-[8px] focus-visible:ring-2 focus-visible:ring-ring focus-visible:outline-none">
        <Logo />
      </Link>

      <div className="mt-14 rounded-full p-4 dark:shadow-[0_0_100px_-30px_var(--primary-glow)]" aria-hidden>
        <ProgressRing progress={1} size={152} stroke={7} trackClassName="stroke-surface-2" barClassName="stroke-primary">
          <p className="tabular font-mono text-[30px] leading-none tracking-[-0.04em] text-foreground">0:20</p>
        </ProgressRing>
      </div>

      <p className="mt-12 font-mono text-[13px] text-muted-foreground">404</p>
      <h1 className="mt-3 text-[34px] leading-[1.06] font-medium tracking-[-0.04em] text-balance sm:text-[44px]">
        Nothing to see here.
      </h1>
      <p className="mt-4 max-w-[40ch] text-[16px] leading-relaxed text-muted-foreground text-pretty">
        This page doesn&apos;t exist. Since you&apos;re looking away anyway, give your eyes twenty seconds, then head
        back.
      </p>
      <Button asChild size="lg" className="mt-8">
        <Link href="/">Back to Eyezen</Link>
      </Button>
    </main>
  );
}
