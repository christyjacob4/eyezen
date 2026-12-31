import type { Metadata } from "next";
import { LegalPage, Mail, Part } from "@/components/home/legal";

export const metadata: Metadata = {
  title: "Privacy Policy · Eyezen",
  description: "What Eyezen collects, what stays on your Mac, and the two things the app goes online for.",
  alternates: { canonical: "/privacy-policy" },
};

export default function PrivacyPolicy() {
  return (
    <LegalPage title="Privacy Policy" updated="December 31, 2026">
      <Part title="1. Information We Collect">
        <p>
          We collect information you provide directly to us, such as when you buy Eyezen Pro or write to us. This may include your name, email address, country, and purchase
          details. We never see your card number.
        </p>
        <p>
          What the app records on your Mac, such as the apps and websites you use, stays on your Mac. It is never sent to us. Eyezen has no accounts, and this website uses no
          cookies or analytics.
        </p>
      </Part>
      <Part title="2. How We Use Your Information">
        <p>
          We use the information we collect to provide, maintain, and improve our services, process transactions, send you technical notices and support messages, and respond
          to your comments and questions.
        </p>
      </Part>
      <Part title="3. Information Sharing">
        <p>
          We do not sell, trade, or otherwise transfer your personal information to third parties. We may share information with service providers who assist us in operating
          our website and conducting our business: Dodo Payments, who take payments and run our licensing, and Cloudflare, who host this website and forward our email.
          Downloads come from GitHub.
        </p>
      </Part>
      <Part title="4. When the App Goes Online">
        <p>
          The app goes online for two things only. When you activate Eyezen Pro, it sends your license key and your Mac&rsquo;s name to Dodo Payments, and it checks the key again
          about once a day.
        </p>
        <p>It also fetches a website&rsquo;s icon from that website, once, and keeps it on your Mac. You can turn this off in Settings.</p>
      </Part>
      <Part title="5. Data Security">
        <p>
          We implement appropriate security measures to protect your personal information. However, no method of transmission over the internet is 100% secure.
        </p>
      </Part>
      <Part title="6. Contact Us">
        <p>
          If you have questions about this Privacy Policy, or want us to delete your information, please contact us at <Mail />.
        </p>
      </Part>
    </LegalPage>
  );
}
