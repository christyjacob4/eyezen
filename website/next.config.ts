import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  experimental: {
    // TypeScript 7 is the native (Go) compiler and ships no JS API,
    // so Next must shell out to the project-local `tsc` for type checks.
    useTypeScriptCli: true,
  },
};

export default nextConfig;
