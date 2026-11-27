import { Button } from "@/components/ui/button";
import { site } from "@/lib/site";

/**
 * Links to the Eyezen Pro checkout. A production build without a checkout URL
 * (see `site.pro.checkout`) shows a disabled "Available soon" button instead.
 */
export function BuyProButton({ size = "lg", className }: { size?: "md" | "lg"; className?: string }) {
  const checkout = site.pro.checkout;

  if (!checkout) {
    return (
      <Button size={size} className={className} disabled>
        Available soon
      </Button>
    );
  }

  return (
    <Button asChild size={size} className={className}>
      <a href={checkout}>Buy Eyezen Pro</a>
    </Button>
  );
}
