import type { Metadata } from "next";
import { LegalPage, Mail, Part } from "@/components/home/legal";
import { site } from "@/lib/site";

export const metadata: Metadata = {
  title: "Refund Policy · Eyezen",
  description: `Refunds for Eyezen Pro, within ${site.pro.refundDays} days of purchase.`,
  alternates: { canonical: "/refund-policy" },
};

export default function RefundPolicy() {
  return (
    <LegalPage title="Refund Policy" updated="December 31, 2026">
      <Part title="1. Refund Eligibility">
        <p>
          We offer refunds within {site.pro.refundDays} days of purchase. After that, refunds are handled on a case-by-case basis.
        </p>
      </Part>
      <Part title="2. How to Request a Refund">
        <p>
          To request a refund, please contact our support team at <Mail /> with your order details and reason for the refund.
        </p>
      </Part>
      <Part title="3. Processing Time">
        <p>Approved refunds will be processed within 5-10 business days and will be credited to the original payment method.</p>
      </Part>
      <Part title="4. After a Refund">
        <p>Your license key stops working, and Eyezen goes back to the free version. Nothing you have recorded is lost.</p>
      </Part>
    </LegalPage>
  );
}
