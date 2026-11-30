import {
  DatabaseIcon,
  FileExportIcon,
  GlobeIcon,
  Delete02Icon,
  UserBlock01Icon,
  ViewOffIcon,
  WifiDisconnected01Icon,
  AnalyticsDownIcon,
} from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { Section } from "@/components/ui/section";

const points = [
  { icon: UserBlock01Icon, title: "No account", text: "Open it and start. There is nothing to sign up for." },
  { icon: WifiDisconnected01Icon, title: "Nothing uploaded", text: "Your activity never leaves your Mac. Eyezen only goes online to check a Pro license key, and to fetch a site's icon from that site." },
  { icon: AnalyticsDownIcon, title: "No telemetry", text: "No analytics, no tracking, no usage pings." },
  { icon: DatabaseIcon, title: "Stored on your Mac", text: "History lives in a local SwiftData store." },
  { icon: GlobeIcon, title: "Domains only", text: "Only the site is saved, never the full address. Titles are optional too." },
  { icon: ViewOffIcon, title: "Per-app exclusions", text: "Leave any app out of tracking entirely." },
  { icon: FileExportIcon, title: "Export anytime", text: "Take everything with you as CSV or JSON, with Eyezen Pro." },
  { icon: Delete02Icon, title: "Delete in one click", text: "Wipe your activity history whenever you like." },
];

export function Privacy() {
  return (
    <Section id="privacy" labelledBy="privacy-title" className="border-t border-border bg-surface-2/50">
      <div className="grid grid-cols-1 gap-12 lg:grid-cols-[minmax(0,4fr)_minmax(0,7fr)] lg:gap-16">
        <div>
          <h2
            id="privacy-title"
            className="max-w-[16ch] text-[32px] leading-[1.06] font-medium tracking-[-0.035em] text-balance sm:text-[40px] lg:text-[46px]"
          >
            Your day stays on your Mac
          </h2>
          <p className="mt-5 max-w-[46ch] text-[16px] leading-relaxed text-muted-foreground text-pretty">
            Activity tracking is only worth having if you can trust it. Eyezen has no servers to send anything to, so
            what it records about your day is yours alone.
          </p>
        </div>

        <ul className="grid grid-cols-1 gap-px overflow-hidden rounded-[14px] border border-border bg-border sm:grid-cols-2">
          {points.map((p, i) => (
            <li
              key={p.title}
              // With an odd count, the last item spans both columns so the grid has no hole.
              className={`flex items-start gap-3.5 bg-surface p-5 ${points.length % 2 === 1 && i === points.length - 1 ? "sm:col-span-2" : ""}`}
            >
              <span className="grid size-9 shrink-0 place-items-center rounded-[10px] bg-surface-2 text-foreground">
                <Icon icon={p.icon} size={17} />
              </span>
              <div>
                <h3 className="text-[14.5px] text-foreground">{p.title}</h3>
                <p className="mt-0.5 text-[13.5px] leading-relaxed text-muted-foreground">{p.text}</p>
              </div>
            </li>
          ))}
        </ul>
      </div>
    </Section>
  );
}
