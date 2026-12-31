import type { Metadata } from "next";
import { LegalPage, Mail, Part } from "@/components/home/legal";
import { site } from "@/lib/site";

export const metadata: Metadata = {
  title: "Refunds · Eyezen",
  description: `Eyezen Pro comes with a full refund within ${site.pro.refundDays} days of buying, for any reason.`,
  alternates: { canonical: "/refunds" },
};

export default function Refunds() {
  return (
    <LegalPage
      title="Refunds"
      updated="31 December 2026"
      summary={`If Eyezen Pro isn’t for you, you can have all of your money back within ${site.pro.refundDays} days of buying it. You don’t need a reason.`}
    >
      <Part title="How to ask">
        <p>
          Write to <Mail /> within {site.pro.refundDays} days of buying, from the email address you bought it with, or include your receipt. That&rsquo;s all we need.
        </p>
      </Part>
      <Part title="How you get it back">
        <p>
          The full amount goes back to the card or account you paid with, through Dodo Payments, who took the payment. Your bank can take a few days to show it.
        </p>
      </Part>
      <Part title="What happens in the app">
        <p>Your license key stops working and Pro features lock. The free app carries on, and nothing you&rsquo;ve recorded is lost.</p>
      </Part>
      <Part title={`After ${site.pro.refundDays} days`}>
        <p>We don&rsquo;t offer refunds after that, except where the law says you&rsquo;re due one. If something isn&rsquo;t working, write to us anyway and we&rsquo;ll try to fix it.</p>
      </Part>
      <Part title="Nothing to cancel">
        <p>Eyezen Pro is one payment, not a subscription, so you won&rsquo;t be charged again. Every download also comes with a free week of Pro, so you can try it before you buy.</p>
      </Part>
    </LegalPage>
  );
}
