import type { Metadata } from "next";
import { Page } from "@/components/home/page-shell";
import { Receipt } from "@/components/home/receipt";

export const metadata: Metadata = {
  title: "Thank you · Eyezen",
  robots: { index: false },
};

/** Where Dodo Payments sends people after they pay, with their license key in the address. */
export default function Thanks() {
  return (
    <Page>
      <Receipt />
    </Page>
  );
}
