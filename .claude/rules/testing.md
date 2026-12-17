---
paths:
  - "tests/**"
  - "src/**/*.test.ts"
  - "src/**/*.test.tsx"
  - "playwright.config.*"
  - "vitest.config.*"
---

# Testing Rules

## E2E (Playwright)
- **Port 3000 busy (usually the owner's own dev server): never skip E2E.** Prefix the run with `E2E_PORT=3100` — Playwright then starts its OWN server on 3100 with empty mail/Sentry keys and its own build folder `.next-e2e`, next to the running dev server (e.g. `E2E_PORT=3100 npm run test:e2e:scoped -- tests/…`, `E2E_PORT=3100 npm run test:e2e:full:bg`). Never reuse the owner's server (it loads the real mail key). Only if 3100 is busy too: ask the owner once (AskUserQuestion) whether the server on 3000 may be stopped. Never hard-code the port in specs; derive URLs from the Playwright `baseURL`
- baseURL must be `http://localhost:<port>`, NEVER `http://127.0.0.1:<port>` — via 127.0.0.1 React never hydrates, forms fall back to native GET submits, and every login runs into a timeout
- On a login timeout, check baseURL/hydration first, never just raise timeouts. Diagnostic: if the password appears as a URL query param (`/login?email=...&password=...`), the page is not hydrated — it is never a timing problem
- Full-suite runs (hundreds of tests, often well over ten minutes) must run against a production build, not `next dev` — the dev server degrades mid-run and produces bogus Mobile-Safari login timeouts in the second half. `npm run test:e2e:full` does the whole sequence (db:reset → build → `next start` → both projects); it deliberately refuses to reuse a server already listening on port 3000. From a skill or any long-running command, start it detached with `npm run test:e2e:full:bg` and follow it with `npm run test:e2e:full:watch` (Monitor) — a run started as a child of a skill command dies with that command, without a report and without an error. Relay every watcher line to the user; never wait silently
- **The E2E scope scales with the QA tier** (see `.claude/skills/qa/SKILL.md`): SMOKE/TARGETED run only the affected spec files via `npm run test:e2e:scoped -- tests/PROJ-X-*.spec.ts` (Chromium). The full run is not optional, it moved — it is a Pre-Deployment Check before the merge to `main`
- A Playwright project with `dependencies` (e.g. one for specs that flip a platform-wide switch and therefore run after `chromium` and `Mobile Safari`) is silently skipped ("did not run") as soon as any test in a dependency ends red. After every full run, also run such projects on their own with `npx playwright test --project=<name> --no-deps`
- For diagnosing individual failures, run single specs with `--project=chromium` — cheap and meaningful
- **A file-level `test.skip(({ browserName }) => …)` skips `beforeAll` but still runs `afterAll`.** Start every such `afterAll` with a guard on what `beforeAll` sets (`if (!tenantId) return`, `if (!api) return`), otherwise the hook crashes under Mobile Safari and Playwright blames the file's last test
- **Announce every local DB reset to the owner first** (`npm run db:reset`, every full run incl. `:bg`): one German line in chat, e.g. „Die lokale Datenbank wird jetzt neu aufgesetzt. Deine lokalen Testdaten sind danach weg, die Testkonten bleiben.“ No need to wait for an answer — he often tests in his own dev server with his own data at the same time
- Run `npm run db:reset` before every full run — specs don't clean up after themselves and the local DB lags behind migrations; `seed.sql` recreates the QA users
- The full E2E suite does NOT run in CI. The `CI` workflow fires on every push to every branch and runs lint + unit tests only — a green CI says nothing about E2E (see `docs/qa/e2e-testsuite-backlog.md`), and nothing about the build either (Vercel covers that). If you add a security workflow, let it run only the tenant-isolation specs against a real local Supabase stack, on `main` and `release/naechster-deploy`

## Testreparaturen unabhängig prüfen
- Gilt für jeden Ablauf (`/frontend`, `/backend`, `/autopilot`, `/deploy`, Fixes ohne Skill): Wird ein **bestehender** Test grün, weil der **Test** geändert wurde statt der App (Erwartung angepasst, Prüfung gelockert, auf einen Browser oder eine Breite beschränkt, übersprungen, Testdaten weggeräumt), liest vor dem Merge nach `main` ein frischer Unter-Agent den Test-Diff gegen. Grund: Wer gerade baut oder deployen will, ist bei der Bewertung eigener Testreparaturen befangen; ein gelockerter Test kann einen echten App-Fehler verdecken
- Der Prüfer (`subagent_type: general-purpose`, im Vordergrund) bekommt den Commit, je Test die behauptete Begründung und die zugehörigen Specs, aber **nicht** das eigene Urteil. Er ändert nichts und urteilt je Test: in Ordnung, bedenklich (verdeckt womöglich einen App-Fehler oder prüft das ursprüngliche Ziel nicht mehr) oder falsch
- Bedenklich oder falsch: nachbessern und erneut prüfen lassen, oder dem Projektinhaber vorlegen. Das Ergebnis kommt mit einem Satz je Test in die QA-Sektion der Spec; Lücken, die der Prüfer findet, ins E2E-Backlog
- Auch eine gewollte, in der Spec beschlossene Verhaltensänderung, für die ein bestehender Test angepasst wird, fällt darunter. Neu geschriebene Tests nicht. Mehrere Reparaturen eines Laufs gehen gesammelt an einen Prüfer
- Die QA-Prüfer selbst ändern keine bestehenden Tests, sie melden sie als Befund

## Selectors
- `getByRole(role, { name })` matches substrings (regex additionally case-insensitive) — use `exact: true` or scope inside the owning region/card. Typical collision: a button "Nicht mehr anzeigen" vs. a selector `/Mehr anzeigen/i` vs. a tab "Mehr" in the mobile tab bar
- **Content that grows with every deploy (e.g. a changelog card on the dashboard) makes every broad `getByText` on that page a time bomb.** A selector that is unique today collides with a future entry and then fails the strict-mode check in **both** browser projects, undetected until the next full run because E2E does not run in CI. On such pages, target the role (`getByRole('heading', …)`) or scope into the owning card; never a bare `getByText`
- Never hardcode data-derived strings (e.g. changelog entry titles) in assertions — derive expectations from the source data (e.g. `CHANGELOG_DATA`), otherwise tests silently rot as data grows

## Unit/Integration (Vitest)
- `vi.clearAllMocks()` does NOT reset the `mockReturnValueOnce` queue (only call history) — each test must consume exactly as many mock chains as it queues, or leftover chains bleed into later tests (typically spurious 404s). A route that resolves the tenant via a profiles lookup first consumes the FIRST `from()` call for that lookup
- Route tests with a mocked `createAdminClient` should guard the admin queries (e.g. a small helper `guardAdminQueries(mockAdminFrom)`): the service role bypasses RLS, so every query needs a real `eq`/`in`/`match` scope. Allow an unscoped table only with a written reason, and name the required scope column for sensitive tables
- zod 4 `z.uuid()` strictly validates RFC-4122 version/variant nibbles — use real v4 UUIDs in fixtures (e.g. `3f9a1b2c-4d5e-4f6a-8b9c-1d2e3f4a5b6c`), not `11111111-1111-...`
