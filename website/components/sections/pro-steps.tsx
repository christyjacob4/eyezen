import { Download04Icon, Key01Icon, Mail01Icon } from "@hugeicons/core-free-icons";
import { Icon } from "@/components/ui/icon";
import { Section, SectionHeader } from "@/components/ui/section";
import { site } from "@/lib/site";

const steps = [
  {
    icon: Download04Icon,
    title: "Download Eyezen",
    text: "Your first week includes Pro, with everything unlocked. There's nothing to sign up for.",
  },
  {
    icon: Mail01Icon,
    title: "Buy Eyezen Pro",
    text: `Pay ${site.pro.price} once at checkout. Your license key arrives by email right after, from Dodo Payments with your receipt.`,
  },
  {
    icon: Key01Icon,
    title: "Paste your key",
    text: "In Eyezen, open Settings › Eyezen Pro and paste the key. Pro unlocks, with every future update included.",
  },
];

export function ProSteps() {
  return (
    <Section id="how-it-works" labelledBy="pro-steps-title" className="border-t border-border bg-surface-2/50">
      <SectionHeader
        id="pro-steps-title"
        title="No account, just a key"
        description="Pro comes with every download for a week. To keep it, buy it once and paste in the key you get by email."
      />

      <ol className="mt-14 grid grid-cols-1 gap-px overflow-hidden rounded-[14px] border border-border bg-border md:grid-cols-3">
        {steps.map((step, i) => (
          <li key={step.title} className="bg-surface p-6 md:p-7">
            <div className="flex items-center justify-between">
              <span className="grid size-9 place-items-center rounded-[10px] bg-surface-2 text-foreground">
                <Icon icon={step.icon} size={17} />
              </span>
              <span className="font-mono text-[13px] text-faint-foreground" aria-hidden>
                {i + 1}
              </span>
            </div>
            <h3 className="mt-5 text-[15px] font-medium text-foreground">{step.title}</h3>
            <p className="mt-1.5 max-w-[40ch] text-[14px] leading-relaxed text-muted-foreground">{step.text}</p>
          </li>
        ))}
      </ol>
    </Section>
  );
}
