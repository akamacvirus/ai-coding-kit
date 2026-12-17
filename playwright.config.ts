import { defineConfig, devices } from '@playwright/test'

// Eigener Port: Läuft auf 3000 schon der Dev-Server des Projektinhabers, startet
// ein Lauf mit `E2E_PORT=3100` seinen EIGENEN Server auf 3100, mit eigenem
// Build-Ordner `.next-e2e` (next.config.ts), statt den fremden Server zu übernehmen.
const E2E_PORT = Number(process.env.E2E_PORT ?? 3000)
const BASE_URL = `http://localhost:${E2E_PORT}`
const ownPort = E2E_PORT !== 3000
const serverCommand =
  (process.env.E2E_SERVER_COMMAND ?? 'npm run dev') + (ownPort ? ` -- -p ${E2E_PORT}` : '')
// `npm run test:e2e:full` setzt E2E_SERVER_COMMAND und testet den Produktions-Build.
const isFullRun = process.env.E2E_SERVER_COMMAND !== undefined

export default defineConfig({
  testDir: './tests',
  // Parallel auf Dateiebene. Teilen sich Specs denselben Testnutzer und dessen
  // Daten, kommt es zu Rennen: dann je Worker eigene Testkonten anlegen
  // (supabase/seed.sql) oder `workers: 1` setzen.
  fullyParallel: false,
  workers: process.env.CI ? 1 : 2,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 1,
  reporter: 'html',
  use: {
    // Immer localhost, nie 127.0.0.1: sonst hydratisiert React unter Next.js nicht.
    baseURL: BASE_URL,
    trace: 'on-first-retry',
  },
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
    { name: 'Mobile Safari', use: { ...devices['iPhone 13'] } },
  ],
  webServer: {
    command: serverCommand,
    url: BASE_URL,
    // Beim Volllauf und auf eigenem Port NIE einen fremden Server übernehmen:
    // sonst misst der Lauf den Dev-Server samt dessen Umgebung statt des
    // gerade gebauten Produktions-Builds.
    reuseExistingServer: isFullRun || ownPort ? false : !process.env.CI,
    timeout: 120_000,
    // Testläufe dürfen keine echten Mails verschicken und nichts an Sentry
    // melden. Hier jeden Schlüssel leeren, der nach außen wirkt.
    env: {
      SENTRY_DSN: '',
      NEXT_PUBLIC_SENTRY_DSN: '',
    },
  },
})
