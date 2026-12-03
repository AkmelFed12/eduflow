import type { NextConfig } from "next";

const additionalDevOrigins =
  process.env.NEXT_ALLOWED_DEV_ORIGINS?.split(",")
    .map((origin) => origin.trim())
    .filter(Boolean) ?? [];

const nextConfig: NextConfig = {
  /* config options here */
  allowedDevOrigins: ["127.0.0.1", ...additionalDevOrigins],
  images: {
    remotePatterns: [
      {
        protocol: "https",
        hostname: "epgloris.com",
        pathname: "/img/**",
      },
      {
        protocol: "https",
        hostname: "www.ecolejulesverne-ci.net",
        pathname: "/wp-content/uploads/**",
      },
      {
        protocol: "https",
        hostname: "farandole.ci",
        pathname: "/wp-content/uploads/**",
      },
    ],
  },
  cacheComponents: true,
  partialPrefetching: true,
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
