"use client";

import * as Accordion from "@radix-ui/react-accordion";
import { MinusSignIcon, PlusSignIcon } from "@hugeicons/core-free-icons";
import { DotPicture } from "@/components/dots/dot-picture";
import { Icon } from "@/components/ui/icon";
import questionCat from "@/lib/dots/pictures/question-cat.json";
import type { Question } from "@/lib/faq";
import { site } from "@/lib/site";
import { Cta } from "./cta";
import { Ground, headline, wide } from "./layout";

export function Faq({ items, title = "Things people ask first" }: { items: Question[]; title?: string }) {
  return (
    <Ground color="pale" id="faq" labelledBy="faq-title">
      <div className={`${wide} grid gap-x-10 gap-y-12 lg:grid-cols-[minmax(0,38fr)_minmax(0,62fr)]`}>
        <div className="flex flex-col items-start">
          <h2 id="faq-title" className={`${headline} max-w-[8em]`}>
            {title}
          </h2>
          <p className="mt-5 max-w-[24em] text-[clamp(17px,1.3vw,20px)] leading-[1.45] text-ink/75">Something else on your mind? Ask in the open, on GitHub.</p>
          <Cta href={site.issues} className="mt-6">
            Ask a question
          </Cta>
          <DotPicture rows={questionCat.rows} className="mt-14 hidden w-[208px] lg:block" />
        </div>

        <Accordion.Root type="single" collapsible defaultValue={items[0].q} className="flex flex-col gap-2.5">
          {items.map((item) => (
            <Accordion.Item
              key={item.q}
              value={item.q}
              className="group rounded-[9px] bg-cream transition-colors duration-200 data-[state=open]:bg-ink data-[state=open]:text-cream"
            >
              <Accordion.Header>
                <Accordion.Trigger className="flex min-h-[74px] w-full items-center justify-between gap-6 rounded-[9px] px-5 py-4 text-left text-[19px] leading-snug sm:px-7 sm:text-[20px]">
                  {item.q}
                  <Icon icon={PlusSignIcon} size={22} strokeWidth={1.6} className="group-data-[state=open]:hidden" />
                  <Icon icon={MinusSignIcon} size={22} strokeWidth={1.6} className="hidden group-data-[state=open]:block" />
                </Accordion.Trigger>
              </Accordion.Header>
              <Accordion.Content className="overflow-hidden data-[state=closed]:animate-accordion-up data-[state=open]:animate-accordion-down">
                <div className="max-w-[43em] px-5 pb-8 text-[17.5px] leading-[1.55] text-cream/78 sm:px-7 [&_a]:text-sun [&_a]:underline [&_a]:underline-offset-4 [&_code]:font-mono [&_code]:text-[15px] [&_code]:tracking-normal [&_code]:text-cream">
                  {item.a}
                </div>
              </Accordion.Content>
            </Accordion.Item>
          ))}
        </Accordion.Root>
      </div>
    </Ground>
  );
}
