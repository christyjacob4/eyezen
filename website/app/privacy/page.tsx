import type { Metadata } from "next";
import Link from "next/link";
import { LegalPage, Mail, Part } from "@/components/home/legal";

export const metadata: Metadata = {
  title: "Privacy policy · Eyezen",
  description: "What Eyezen keeps on your Mac, the two times it goes online, and what happens when you buy Eyezen Pro.",
  alternates: { canonical: "/privacy" },
};

export default function PrivacyPolicy() {
  return (
    <LegalPage
      title="Privacy policy"
      updated="31 December 2026"
      summary="What you do on your Mac stays on your Mac. There’s no account and no analytics, and we don’t have a server your activity could go to."
    >
      <Part title="What the app keeps on your Mac">
        <p>
          Eyezen records which apps and websites you use and for how long, your breaks, and your settings. If you allow it, it also keeps window and tab titles. It&rsquo;s all
          stored on your Mac, and we can&rsquo;t see any of it.
        </p>
        <p>In Settings, you can choose what&rsquo;s recorded and how long it&rsquo;s kept, leave out apps, or delete all of it.</p>
      </Part>
      <Part title="When the app goes online">
        <p>There are two times:</p>
        <ul>
          <li>
            <strong className="font-medium">To check a Pro license.</strong> When you activate Eyezen Pro, the app sends your license key and your Mac&rsquo;s name to Dodo Payments, who
            run the licensing. After that it checks the key about once a day.
          </li>
          <li>
            <strong className="font-medium">To fetch a site&rsquo;s icon.</strong> The app asks the website itself for its icon, once, and keeps it on your Mac. As with any visit, that site sees your
            internet address. You can turn this off in Settings.
          </li>
        </ul>
      </Part>
      <Part title="When you buy Eyezen Pro">
        <p>
          Dodo Payments collects your name, email, billing address and payment details to take the payment and send your key. We can see your name, email, country and
          what you bought, and we use them only to help you with your purchase. We never see your card number. Dodo&rsquo;s own{" "}
          <a href="https://dodopayments.com/privacy-policy">privacy policy</a> covers what they do.
        </p>
      </Part>
      <Part title="When you visit this website">
        <p>
          We don&rsquo;t use cookies, analytics or ads. The site runs on Cloudflare, who see your internet address and basic details about the request, to deliver the page and
          keep it safe. Downloads come from GitHub, who see the same.
        </p>
        <p>After you buy, the page that thanks you shows your license key. It&rsquo;s shown in your browser only, and we don&rsquo;t store it.</p>
      </Part>
      <Part title="When you write to us">
        <p>We keep your message and email address for as long as we need them to help you, and don&rsquo;t use them for anything else.</p>
      </Part>
      <Part title="Your choices">
        <p>
          You can ask what we have about you, or ask us to correct or delete it, at <Mail />. We never sell your data. Some records of a purchase have to be kept for tax, by
          Dodo Payments.
        </p>
      </Part>
      <Part title="Changes">
        <p>
          If this changes, the new version goes on this page with a new date. See also our <Link href="/terms">terms of use</Link>.
        </p>
      </Part>
    </LegalPage>
  );
}
