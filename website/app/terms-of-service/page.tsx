import type { Metadata } from "next";
import Link from "next/link";
import { LegalPage, Mail, Part } from "@/components/home/legal";

export const metadata: Metadata = {
  title: "Terms of Service · Eyezen",
  description: "The terms for using the Eyezen app, Eyezen Pro and eyezen.dev.",
  alternates: { canonical: "/terms-of-service" },
};

export default function TermsOfService() {
  return (
    <LegalPage title="Terms of Service" updated="December 31, 2026">
      <Part title="1. Acceptance of Terms">
        <p>By accessing and using Eyezen, you accept and agree to be bound by the terms and provision of this agreement.</p>
      </Part>
      <Part title="2. Use of Service">
        <p>
          Eyezen provides a Mac app that reminds people to rest their eyes, guides short eye exercises, and shows where their time went. You agree to use the service only
          for lawful purposes. Eyezen is not medical advice.
        </p>
      </Part>
      <Part title="3. Eyezen Pro">
        <p>
          Eyezen Pro is an optional upgrade, unlocked with a license key. You are responsible for keeping your key private. Eyezen reserves the right to disable any key that is
          shared, resold, or bought with a fraudulent payment.
        </p>
      </Part>
      <Part title="4. Payment Terms">
        <p>
          Eyezen Pro is a one-time payment, taken by Dodo Payments, our reseller. Payments are non-refundable unless otherwise stated in our{" "}
          <Link href="/refund-policy">refund policy</Link>. All prices are in USD and are subject to change.
        </p>
      </Part>
      <Part title="5. Limitation of Liability">
        <p>
          Eyezen shall not be liable for any indirect, incidental, special, consequential, or punitive damages resulting from your use of or inability to use the service.
        </p>
      </Part>
      <Part title="6. Contact">
        <p>
          For questions about these Terms, contact us at <Mail />.
        </p>
      </Part>
    </LegalPage>
  );
}
