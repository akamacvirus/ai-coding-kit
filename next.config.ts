import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Eigener Build-Ordner für Testläufe auf eigenem Port (E2E_PORT, siehe
  // playwright.config.ts). So stört ein Testserver weder den laufenden
  // Dev-Server auf 3000 noch dessen `.next`.
  distDir:
    process.env.NEXT_DIST_DIR ||
    (process.env.E2E_PORT && process.env.E2E_PORT !== "3000" ? ".next-e2e" : ".next"),

  // Workspace-Wurzel fest auf dieses Projekt, damit Next.js nicht eine fremde
  // Lockdatei in einem übergeordneten Ordner als Wurzel nimmt.
  turbopack: {
    root: __dirname,
  },
};

export default nextConfig;
