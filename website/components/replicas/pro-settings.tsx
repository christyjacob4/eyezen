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
    <div aria-hidden className={cn("overflow-hidden rounded-[16px] border border-border bg-surface shadow-float", className)}>
      <div className="grid h-10 grid-cols-[1fr_auto_1fr] items-center border-b border-border px-3.5">
        <span className="flex gap-2">
          <span className="size-2.5 rounded-full bg-[#ff5f57]" />
          <span className="size-2.5 rounded-full bg-[#febc2e]" />
          <span className="size-2.5 rounded-full bg-[#28c840]" />
        </span>
        <span className="text-[12.5px] font-medium text-foreground">Eyezen Pro</span>
      </div>

      <div className="space-y-5 bg-surface-2 p-4 select-none sm:p-6 dark:bg-background">
        <Group>
          <div className="flex items-center gap-3.5 p-4">
            <span className="grid size-9 shrink-0 place-items-center rounded-full bg-primary text-white dark:text-primary-foreground">
              <Icon icon={StarIcon} size={17} strokeWidth={2} />
            </span>
            <div className="min-w-0">
              <p className="text-[14px] font-medium text-foreground">Your free week: 5 days left</p>
              <p className="mt-0.5 text-[12.5px] leading-snug text-muted-foreground">
                Everything in Pro is on until then. Unlock it for good to keep it.
              </p>
            </div>
          </div>
        </Group>

        <div>
          <Group>
            <div className="flex flex-wrap items-center justify-between gap-3 p-4">
              <div>
                <p className="text-[14px] font-medium text-foreground">{site.pro.price}, once</p>
                <p className="mt-0.5 text-[12.5px] text-muted-foreground">Every future update included.</p>
              </div>
              <span className="rounded-full bg-primary-ink px-3.5 py-1.5 text-[12.5px] font-medium text-primary-foreground">
                Buy Eyezen Pro
              </span>
            </div>
          </Group>
          <Note>You&rsquo;ll get your license key by email right after checkout.</Note>
        </div>

        <div>
          <p className="mb-1.5 px-1 text-[12px] font-medium text-muted-foreground">Already bought it?</p>
          <Group>
            <div className="flex items-center gap-2 p-3">
              <span className="min-w-0 flex-1 truncate rounded-[7px] border border-border-strong bg-surface px-2.5 py-1.5 font-mono text-[12px] text-faint-foreground">
                Paste your license key
              </span>
              <span className="rounded-[7px] border border-border bg-surface-2 px-3 py-1.5 text-[12.5px] text-muted-foreground">
                Activate
              </span>
            </div>
          </Group>
          <Note>Your key is in the email from Dodo Payments that came with your receipt.</Note>
        </div>
      </div>
    </div>
  );
}

function Group({ children }: { children: React.ReactNode }) {
  return <div className="rounded-[10px] border border-border bg-surface">{children}</div>;
}

function Note({ children }: { children: React.ReactNode }) {
  return <p className="mt-1.5 px-1 text-[11.5px] leading-snug text-muted-foreground">{children}</p>;
}
