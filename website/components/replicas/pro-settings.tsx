import { StarIcon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { site } from "@/lib/site";
import { cn } from "@/lib/utils";

/**
 * A replica of the app's Settings › Eyezen Pro during the free week: where the
 * week stands, the buy button and the license key field. Drawn, not interactive.
 */
export function ProSettings({ className }: { className?: string }) {
  return (
    <div aria-hidden className={cn("rounded-[12px] bg-cream p-4 text-ink shadow-[0_0_0_1px_rgb(23_33_28/0.14)] select-none sm:p-6", className)}>
      <span className="flex gap-2">
        <span className="size-3 rounded-full bg-[#ff5f57]" />
        <span className="size-3 rounded-full bg-[#febc2e]" />
        <span className="size-3 rounded-full bg-[#28c840]" />
      </span>
      <p className="app-title mt-5 text-[42px] leading-none">Eyezen Pro</p>

      <Group className="mt-5 flex items-center gap-3.5">
        <span className="grid size-9 shrink-0 place-items-center rounded-full bg-[#0c7f3e] text-cream">
          <Icon icon={StarIcon} size={18} strokeWidth={2.2} />
        </span>
        <div className="min-w-0">
          <p className="app-title text-[20px] leading-tight">Your free week: 5 days left</p>
          <p className="mt-0.5 text-[12.5px] leading-snug text-ink/84">Everything in Pro is on until then. Unlock it for good to keep it.</p>
        </div>
      </Group>

      <Group className="mt-3 flex flex-wrap items-center justify-between gap-3">
        <div>
          <p className="app-title text-[27px] leading-tight">{site.pro.price}, once</p>
          <p className="text-[12.5px] text-ink/84">Every future update included.</p>
        </div>
        <span className="rounded-[7px] bg-ink px-4 py-2 text-[13.5px] font-medium text-cream">Buy Eyezen Pro</span>
      </Group>
      <Note>You&rsquo;ll get your license key by email right after checkout.</Note>

      <p className="mt-5 mb-2 px-1 text-[13px] font-semibold">Already bought it?</p>
      <Group className="flex items-center gap-2">
        <span className="min-w-0 flex-1 truncate rounded-[6px] bg-white px-3 py-2 font-mono text-[12px] text-ink/70 ring-1 ring-ink/14">Paste your license key</span>
        <span className="rounded-[6px] bg-ink/6 px-3 py-2 text-[12.5px] font-medium text-ink/72">Activate</span>
      </Group>
      <Note>Your key is in the email from Dodo Payments that came with your receipt.</Note>
    </div>
  );
}

function Group({ className, children }: { className?: string; children: React.ReactNode }) {
  return <div className={cn("rounded-[10px] bg-ink/4 p-3.5", className)}>{children}</div>;
}

function Note({ children }: { children: React.ReactNode }) {
  return <p className="mt-2 px-1 text-[11.5px] leading-snug text-ink/84">{children}</p>;
}
