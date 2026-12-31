import type { Metadata } from "next";
import Link from "next/link";
import { LegalPage, Part } from "@/components/home/legal";
import { site } from "@/lib/site";

export const metadata: Metadata = {
  title: "Terms of use · Eyezen",
  description: "The terms for using the Eyezen app, Eyezen Pro and eyezen.dev, in plain words.",
  alternates: { canonical: "/terms" },
};

export default function Terms() {
  return (
    <LegalPage
      title="Terms of use"
      updated="31 December 2026"
      summary="Eyezen is free to use. Eyezen Pro is one payment, and you have 7 days to change your mind. These are the details, in plain words."
    >
      <Part title="Who this is between">
        <p>
          Eyezen is made by Christy Jacob (&ldquo;we&rdquo; here). These terms cover the Eyezen app, Eyezen Pro and this website. By using them, you
          agree to these terms.
        </p>
      </Part>
      <Part title="Using Eyezen">
        <p>You can use Eyezen for free, for yourself or for work, for as long as you like. Please don&rsquo;t sell it, pass it off as your own, or get around its licensing.</p>
      </Part>
      <Part title="Eyezen Pro">
        <p>
          Eyezen Pro costs {site.pro.price}, once, plus any sales tax where you live. It isn&rsquo;t a subscription, and every future update is included. You get a
          license key by email, which unlocks Pro in the app.
        </p>
        <p>The key is for you. Please don&rsquo;t share or publish it. We can switch off a key that has been shared or was bought with a stolen card.</p>
      </Part>
      <Part title="Paying">
        <p>
          Eyezen Pro is sold through Dodo Payments, our reseller. They take the payment, handle sales tax and send your receipt, and their own terms apply to the
          payment itself. We never see your card number.
        </p>
      </Part>
      <Part title="Refunds">
        <p>
          You can have your money back within {site.pro.refundDays} days of buying, for any reason. See <Link href="/refunds">Refunds</Link>.
        </p>
      </Part>
      <Part title="Not medical advice">
        <p>
          Eyezen reminds you to rest your eyes. It isn&rsquo;t medical advice, and it doesn&rsquo;t diagnose or treat anything. If your eyes hurt or your sight changes, see
          an eye doctor.
        </p>
      </Part>
      <Part title="What we can and can’t promise">
        <p>
          We work to make Eyezen reliable, but we provide it as it is, and can&rsquo;t promise it will always work or suit every need. As far as the law allows, we aren&rsquo;t
          responsible for indirect losses, such as lost work or data, and the most we would owe you is what you paid for Eyezen.
        </p>
        <p>Nothing here takes away rights the law gives you.</p>
      </Part>
      <Part title="Changes">
        <p>If we change these terms, the new version goes on this page with a new date. A change won&rsquo;t take away what you&rsquo;ve already paid for.</p>
      </Part>
    </LegalPage>
  );
}
