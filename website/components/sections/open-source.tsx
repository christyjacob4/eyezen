import { GithubIcon } from "@hugeicons/core-free-icons";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { Block, Section } from "@/components/ui/section";
import { site } from "@/lib/site";

const stack = ["Swift 6", "SwiftUI", "SwiftData", "App Intents", "MIT license"];

export function OpenSource() {
  return (
    <Section id="open-source" labelledBy="open-source-title" className="border-t border-border">
      <Block className="overflow-hidden">
        <div className="grid grid-cols-1 lg:grid-cols-2">
          <div className="p-5 sm:p-10">
            <h2
              id="open-source-title"
              className="max-w-[16ch] text-[32px] leading-[1.06] font-medium tracking-[-0.035em] text-balance sm:text-[40px]"
            >
              Free and open source. No catch.
            </h2>
            <p className="mt-5 max-w-[46ch] text-[16px] leading-relaxed text-muted-foreground text-pretty">
              There&rsquo;s no pro tier, no trial and no account. Eyezen is MIT licensed: read the code, build it
              yourself, or help make it better.
            </p>
            <ul className="mt-6 flex flex-wrap gap-1.5">
              {stack.map((item) => (
                <li key={item} className="rounded-full border border-border bg-surface-2 px-2.5 py-1 text-[12.5px] text-muted-foreground">
                  {item}
                </li>
              ))}
            </ul>
            <div className="mt-8 flex flex-wrap gap-3">
              <Button asChild variant="secondary">
                <a href={site.repo} target="_blank" rel="noreferrer">
                  <Icon icon={GithubIcon} size={17} />
                  View on GitHub
                </a>
              </Button>
              <Button asChild variant="ghost">
                <a href={site.issues} target="_blank" rel="noreferrer">
                  Report an issue
                </a>
              </Button>
            </div>
          </div>

          <div className="dark border-t border-border bg-[#121110] p-6 sm:p-10 lg:border-t-0 lg:border-l">
            <div className="overflow-hidden rounded-[12px] border border-border bg-surface">
              <div className="flex h-9 items-center gap-2 border-b border-border px-3.5" aria-hidden>
                <span className="size-2.5 rounded-full bg-[#ff5f57]" />
                <span className="size-2.5 rounded-full bg-[#febc2e]" />
                <span className="size-2.5 rounded-full bg-[#28c840]" />
                <span className="ml-2 text-[11.5px] text-muted-foreground">Build from source</span>
              </div>
              <pre className="p-4 font-mono text-[12.5px] leading-7 whitespace-pre-wrap text-foreground [overflow-wrap:anywhere] sm:whitespace-pre sm:[overflow-wrap:normal] sm:overflow-x-auto">
                <code>
                  <span className="text-muted-foreground"># Clone the repository</span>
                  {"\n"}
                  <span className="text-primary">$</span> git clone {site.repo}
                  {"\n"}
                  <span className="text-primary">$</span> open eyezen/eyezen.xcodeproj
                  {"\n\n"}
                  <span className="text-muted-foreground"># Or install the release build</span>
                  {"\n"}
                  <span className="text-primary">$</span> {site.brew}
                </code>
              </pre>
            </div>
          </div>
        </div>
      </Block>
    </Section>
  );
}
