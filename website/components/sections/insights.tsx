import { AiProgrammingIcon, AppWindowMacIcon, BrowserIcon, SlidersHorizontalIcon } from "@hugeicons/core-free-icons";
import { DashboardWindow } from "@/components/replicas/dashboard-window";
import { Icon } from "@/components/ui/icon";
import { Section, SectionHeader } from "@/components/ui/section";

const details = [
  {
    icon: AppWindowMacIcon,
    title: "Apps and windows",
    text: "The app in front, plus window titles for editors and terminals. Idle time is left out.",
  },
  {
    icon: BrowserIcon,
    title: "Browser tabs",
    text: "The active tab's site and title in Chrome, Safari, Arc, Brave, Edge and Dia.",
  },
  {
    icon: AiProgrammingIcon,
    title: "Claude Code sessions",
    text: "Which project and what each session was about, read locally from ~/.claude.",
  },
  {
    icon: SlidersHorizontalIcon,
    title: "You decide what counts",
    text: "Exclude any app, or switch to domains only and drop page titles altogether.",
  },
];

export function Insights() {
  return (
    <Section id="insights" labelledBy="insights-title" className="border-t border-border bg-surface-2/50">
      <SectionHeader
        id="insights-title"
        title="See where your day actually went"
        description="Eyezen keeps a quiet log of what you worked on: apps, sites, and the Claude Code sessions behind them, next to your focus time, breaks and streaks."
      />

      <div className="mt-14">
        <DashboardWindow />
        <p className="mt-3 text-[13px] text-muted-foreground">Sample data, shown for illustration.</p>
      </div>

      <ul className="mt-12 grid grid-cols-1 gap-x-8 gap-y-8 sm:grid-cols-2 lg:grid-cols-4">
        {details.map((item) => (
          <li key={item.title}>
            <span className="grid size-9 place-items-center rounded-[10px] border border-border bg-surface text-foreground shadow-block">
              <Icon icon={item.icon} size={17} />
            </span>
            <h3 className="mt-4 text-[15px] font-medium text-foreground">{item.title}</h3>
            <p className="mt-1.5 text-[14px] leading-relaxed text-muted-foreground">{item.text}</p>
          </li>
        ))}
      </ul>
    </Section>
  );
}
