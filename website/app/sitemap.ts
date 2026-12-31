import type { MetadataRoute } from "next";
import { siteUrl } from "@/lib/site";

export const dynamic = "force-static";

export default function sitemap(): MetadataRoute.Sitemap {
  return [
    { url: `${siteUrl}/`, changeFrequency: "monthly", priority: 1 },
    { url: `${siteUrl}/research`, changeFrequency: "monthly", priority: 0.8 },
    { url: `${siteUrl}/pro`, changeFrequency: "monthly", priority: 0.8 },
    { url: `${siteUrl}/terms-of-service`, changeFrequency: "yearly", priority: 0.2 },
    { url: `${siteUrl}/privacy-policy`, changeFrequency: "yearly", priority: 0.2 },
    { url: `${siteUrl}/refund-policy`, changeFrequency: "yearly", priority: 0.2 },
  ];
}
