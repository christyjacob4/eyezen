"use client";

import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import { Copy01Icon, Tick02Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";
import { CopyCommand } from "./copy-command";
import { Cta } from "./cta";
import { wide } from "./layout";

type Purchase = { state: "paid" | "waiting" | "failed"; keys: string[] };
const unknown: Purchase = { state: "paid", keys: [] };

let purchase: Purchase | undefined;
/**
 * What Dodo Payments put in the address. It's read once, then taken out of the address, so the
 * key isn't left in the browser's history or passed on with a shared link.
 */
function readPurchase(): Purchase {
  if (purchase) return purchase;
  const params = new URLSearchParams(window.location.search);
  const status = params.get("status");
  // Only what looks like a key, as anyone can write an address.
  const keys = (params.get("license_key") ?? "").split(",").filter((key) => /^[A-Za-z0-9-]{8,64}$/.test(key));
  purchase = { state: !status || status === "succeeded" ? "paid" : status === "processing" ? "waiting" : "failed", keys };
  return purchase;
}
const never = () => () => {};

export function Receipt() {
  const { state, keys } = useSyncExternalStore(never, readPurchase, () => unknown);
  useEffect(() => {
    if (window.location.search) window.history.replaceState(window.history.state, "", window.location.pathname);
  }, []);

  if (state === "failed") {
    return (
      <Shell title="That payment didn’t go through">
        <p>You haven&rsquo;t been charged. You can try again, or use another card.</p>
        <Cta href="/pro" className="mt-8">
          Back to Eyezen Pro
        </Cta>
      </Shell>
    );
  }
  return (
    <Shell title={state === "waiting" ? "Nearly there" : "Thank you"}>
      {state === "waiting" ? (
        <p>Your payment is still going through. Your license key arrives by email as soon as it&rsquo;s done.</p>
      ) : keys.length > 0 ? (
        <>
          <p>Eyezen Pro is yours. Here&rsquo;s your license key, which is also in the email from Dodo Payments.</p>
          <div className="mt-8 space-y-3">
            {keys.map((key) => (
              <LicenseKey key={key} value={key} />
            ))}
          </div>
        </>
      ) : (
        <p>Eyezen Pro is yours. Your license key is in the email from Dodo Payments, with your receipt.</p>
      )}
      <ol className="mt-12 grid gap-4 md:grid-cols-3 lg:gap-6">
        {[
          ["Open Eyezen", "It’s in your menu bar. If you don’t have it yet, paste the line below in Terminal."],
          ["Go to Settings, then Eyezen Pro", "Paste your key and press Activate."],
          ["That’s it", "Pro is on, with every future update included."],
        ].map(([title, text]) => (
          <li key={title} className="rounded-[10px] bg-cream p-6 lg:p-8">
            <h2 className="display text-[clamp(26px,2vw,32px)] leading-[1.08] tracking-[-0.035em]">{title}</h2>
            <p className="mt-3 text-[17px] leading-[1.45] text-ink/80">{text}</p>
          </li>
        ))}
      </ol>
      <div className="mt-10 flex flex-wrap items-center gap-x-8 gap-y-4">
        <CopyCommand />
        <p className="text-[17px]">
          No email, or something wrong? Write to{" "}
          <a href={`mailto:${site.support}`} className="underline underline-offset-[3px]">
            {site.support}
          </a>
        </p>
      </div>
    </Shell>
  );
}

function Shell({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section aria-labelledby="thanks-title" className="min-h-[86svh] bg-leaf pt-[132px] pb-20 text-ink sm:pt-[168px] lg:pb-28">
      <div className={wide}>
        <h1 id="thanks-title" className="display text-[clamp(46px,5.6vw,94px)] leading-[0.96]">
          {title}
        </h1>
        <div className="mt-6 text-[clamp(18px,1.4vw,22px)] leading-[1.45]">{children}</div>
      </div>
    </section>
  );
}

function LicenseKey({ value }: { value: string }) {
  const [copied, setCopied] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  useEffect(() => () => clearTimeout(timer.current), []);

  async function copy() {
    try {
      await navigator.clipboard.writeText(value);
    } catch {
      return; // No clipboard here. The key is still there to select.
    }
    setCopied(true);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setCopied(false), 1800);
  }

  return (
    <div className="flex max-w-[720px] flex-wrap items-center justify-between gap-4 rounded-[10px] bg-ink p-4 pl-6 text-cream">
      <code className="min-w-0 font-mono text-[clamp(15px,1.3vw,19px)] tracking-normal break-all select-all">{value}</code>
      <button type="button" onClick={copy} className={cn("inline-flex h-11 items-center gap-3 rounded-[7px] px-4 text-[17px] transition-colors", copied ? "bg-sun text-ink" : "bg-cream text-ink hover:bg-pale")}>
        {copied ? "Copied" : "Copy key"}
        <Icon icon={copied ? Tick02Icon : Copy01Icon} size={18} />
      </button>
      <span className="sr-only" aria-live="polite">
        {copied ? "License key copied" : ""}
      </span>
    </div>
  );
}
