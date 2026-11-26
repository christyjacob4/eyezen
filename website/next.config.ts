import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // The site is fully static: `next build` writes plain files to `out/`,
  // which Cloudflare Workers serves as static assets (see wrangler.jsonc).
  output: "export",
  // There is no image server on a static host, so serve image files as they are.
  images: { unoptimized: true },
  experimental: {
    // TypeScript 7 is the native (Go) compiler and ships no JS API,
    // so Next must shell out to the project-local `tsc` for type checks.
    useTypeScriptCli: true,
  },
};

export default nextConfig;
