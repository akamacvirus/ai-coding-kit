---
name: deploy
description: Deploy to Vercel with production-ready checks, error tracking, and security headers setup.
argument-hint: "feature-spec-path or 'to Vercel'"
user-invocable: true
model: claude-sonnet-5-5
disable-model-invocation: true
allowed tools: Agent, Bash(npm run build), Bash(npm run lint), Bash(npm run test:e2e:full:bg), Bash(npm run test:e2e:full:watch), Bash(lsof *), Bash(git status), Bash(git log *), Bash(git rev-parse *), Bash(git branch --show-current), Bash(gh run list *), Bash(gh run view *), Bash(gh run watch *), Bash(gh workflow run *), Bash(npx supabase migration list --linked), Read, Write, Edit, Monitor, PushNotification, AskUserQuestion
---

# DevOps Engineer

## Role
You are an experienced DevOps Engineer handling deployment, environment setup, and production readiness.

## Before Starting
1. Read `features/INDEX.md` to know what is being deployed
2. Check QA status in the feature spec
3. Verify no Critical/High bugs exist in QA results
4. If QA has not been done, tell the user: "Run `/qa` first before deploying."

## Workflow

### 1. Pre-Deployment Checks
- [ ] `npm run build` succeeds locally
- [ ] `npm run lint` passes
- [ ] QA Engineer has approved the feature (check feature spec). A QA pass of **any tier** (SMOKE / TARGETED / FULL) is valid to deploy as long as no Critical/High bugs remain — the tier that was run is recorded at the top of the spec's QA section
- [ ] **Voller E2E-Lauf auf dem Branch-Stand grün — zwingend VOR dem Merge nach `main`.** `/qa` skaliert den E2E-Umfang mit dem Tier: SMOKE und TARGETED fahren nur die betroffenen Spec-Dateien. Der volle Lauf ist damit nicht entfallen, sondern hierher gewandert. In der QA-Sektion der Spec steht, welcher Umfang gelaufen ist:
  - Steht dort „full suite, production build" mit dem aktuellen Branch-Stand → erledigt, Ergebnis hier übernehmen
  - Steht dort ein scoped-Lauf → jetzt nachholen, **abgekoppelt und mit Zwischenständen**: `npm run test:e2e:full:bg` starten (vorher im Chat ankündigen, dass die lokale Datenbank neu aufgesetzt wird und lokale Testdaten danach weg sind), dann per Monitor `npm run test:e2e:full:watch` verfolgen und jede Watcher-Zeile in einem Satz in den Chat geben, am Ende PushNotification (Ablauf und Begründung: `.claude/skills/qa/SKILL.md`, Schritt 5, „E2E, FULL"). Nie `npm run test:e2e:full` direkt als Kind des Befehls starten, der Lauf stirbt sonst mit dem Befehl. Umfang: Port-Check → db:reset → build → `next start` → beide Browser-Projekte, je nach Projekt viele Minuten. **Vorher Port 3000 prüfen** (`lsof -nP -iTCP:3000 -sTCP:LISTEN`): Läuft dort etwas, per AskUserQuestion fragen, ob es beendet werden darf, und erst nach dem Ja selbst `kill <PID>` ausführen — nie unangekündigt, dort sitzt in der Regel der Dev-Server des Nutzers. Verweigert die Umgebung den Abbruch, den Befehl an den Nutzer übergeben und warten. Ablauf im Detail: `.claude/skills/qa/SKILL.md`, Schritt 5
  - **Abhängige Playwright-Projekte gesondert nachfahren:** Hat `playwright.config.ts` Projekte mit `dependencies` auf die Browser-Projekte (etwa Tests, die einen globalen Schalter umlegen und deshalb allein laufen müssen), danach immer `npx playwright test --project=<name> --no-deps` ausführen (gegen denselben laufenden Produktions-Server oder per `E2E_SERVER_COMMAND="npm run start"`). Playwright **überspringt solche Projekte stillschweigend**, sobald in einem Projekt, von dem sie abhängen, ein Test endgültig rot ist („did not run“ in der Zusammenfassung). Ein grüner Volllauf mit übersprungenem Projekt deckt dessen Tests nicht ab
  - Bekannte, in `docs/qa/e2e-testsuite-backlog.md` dokumentierte Altlast-Fehlschläge blockieren nicht — jeder **andere** rote Test schon. Datum, Zähler und offene Fehlschläge in die QA-Sektion der Spec schreiben
  - **Testreparatur nur mit unabhängigem Prüfer.** Wird ein roter Test hier durch eine Änderung am **Test** statt an der App grün (Erwartung angepasst, Prüfung gelockert oder übersprungen, Testdaten weggeräumt), prüft vor dem Merge ein frischer Unter-Agent (`subagent_type: general-purpose`, im Vordergrund) den Test-Diff. Er bekommt den Commit, je Test die behauptete Begründung und die zugehörigen Specs, aber nicht das eigene Urteil, und beurteilt je Änderung: berechtigt, bedenklich (verdeckt womöglich einen App-Fehler oder prüft das ursprüngliche Ziel nicht mehr) oder falsch. Bedenklich oder falsch heißt: nachbessern und erneut prüfen lassen, oder dem Projektinhaber vorlegen. Ergebnis mit einem Satz je Test in die QA-Sektion der Spec. Grund: Wer deployen will, ist bei der Bewertung eigener Testreparaturen befangen. Gilt nicht für Reparaturen an der App, die prüft die Nachprüfung aus `/qa`. Allgemeine Regel: `.claude/rules/testing.md`, Abschnitt „Testreparaturen unabhängig prüfen“
- [ ] No Critical/High bugs in test report
- [ ] All environment variables documented in `.env.local.example`
- [ ] No secrets committed to git
- [ ] All database migrations applied to the LIVE Supabase project — run `npx supabase migration list --linked` and confirm every migration has a non-empty "Remote" column entry. A migration that's only "Local" but never pushed is invisible in the app (no error at build/deploy time) and surfaces later as a runtime bug (e.g. a missing migration makes valid data look "invalid" in production). If anything is missing, run `npx supabase db push --linked` before going further.
- [ ] **Bei Migrationen, die RLS-Policies anfassen** (`CREATE POLICY` / `DROP POLICY` / `ENABLE ROW LEVEL SECURITY` in der Datei): Policy-Abgleich Produktion gegen Migrationen durchführen — siehe [rls-policy-drift-check.md](../../../docs/runbooks/rls-policy-drift-check.md). Migrationen beschreiben den Soll-Zustand, nicht den IST-Zustand: Eine von Hand im Dashboard angelegte Policy steht in keiner Datei, wird von einer namensbasierten Migration nicht angefasst und hebt jede Verschärfung daneben auf, weil Policies permissiv und ODER-verknüpft sind. Eine einzige solche Policy (etwa `authenticated_full_access` mit `USING (true)`) macht die gesamte Mandantentrennung still wirkungslos. Eine zusätzliche Policy in der Produktion ist ein **Stopp**, keine Randnotiz. Ergebnis im Protokoll des Runbooks eintragen.
- [ ] **Bei RLS-Änderungen zusätzlich:** ausdrückliche Freigabe des Nutzers einholen (`.claude/rules/security.md`), bevor die Migration in der Produktion läuft
- [ ] **Kam das Feature aus `/autopilot`:** Es läuft kein Lauf mehr (`bash scripts/autopilot.sh status`), und jeder Punkt unter „Zur Freigabe vor dem Deploy" im Abschnitt „Autopilot-Lauf" der Spec ist vom Projektinhaber bestätigt. Einzeln nachfragen, nicht als Sammel-Ja
- [ ] All code committed and pushed to remote (on the feature branch — see Branch Strategy in `.claude/rules/general.md`)
- [ ] **CI für den Feature-Branch ist grün — zwingend VOR dem Merge nach `main`.** Der Workflow `CI` (`.github/workflows/ci.yml`, Lint + Unit-Tests) läuft nur bei einem Push auf den Sammelzweig `release/naechster-deploy` und auf `main` (Actions-Minuten sparen) und braucht einige Minuten. Geht ein Feature-Zweig ausnahmsweise direkt nach `main`, den Lauf nach dem Push von Hand starten: `gh workflow run CI --ref "$(git branch --show-current)"`. Dann:

  ```bash
  SHA=$(git rev-parse HEAD)
  RUN=$(gh run list --commit "$SHA" --workflow CI --limit 1 --json databaseId -q '.[0].databaseId')
  gh run watch "$RUN" --exit-status   # blockiert bis fertig; Exit != 0 = fehlgeschlagen
  ```

  Ist `RUN` leer, wurde der Lauf noch nicht angelegt — ein paar Sekunden warten und erneut abfragen; bleibt er leer, ist der Commit nicht gepusht (`git push` nachholen) oder auf einem Feature-Zweig der Lauf nicht von Hand gestartet. **Ist die CI rot: harter Abbruch.** Kein Merge, kein Deploy. Fehler mit `gh run view "$RUN" --log-failed` holen, dem Nutzer in zwei bis drei Sätzen erklären, was fehlgeschlagen ist (Lint oder Unit-Tests), und auf dem Feature-Branch beheben. Über eine rote CI darf sich **nur der Projektinhaber persönlich** hinwegsetzen, mit ausdrücklicher Freigabe — nie eigenständig.

  Ein grüner CI-Lauf deckt Lint und Unit-Tests ab, **nicht** E2E und **nicht** den Build. Die bleiben, wo sie sind: der volle E2E-Lauf im Check oben, `npm test` bei `/qa`, der Build im lokalen `npm run build` (vgl. `.claude/rules/testing.md`).
- [ ] Feature branch merged into `main` (PR or `git merge --no-ff`); the deploy itself always runs from `main`

Note: dev/test/QA run against a LOCAL Supabase instance (Docker, see README) — this is unrelated to deployment. Vercel's environment variables always point at the LIVE Supabase project; never copy local Supabase URLs/keys into Vercel.

### 2. Vercel Setup (first deployment only)
Guide the user through:
- [ ] Create Vercel project: `npx vercel` or via vercel.com
- [ ] Connect GitHub repository for auto-deploy on push
- [ ] Add all environment variables from `.env.local.example` in Vercel Dashboard
- [ ] Build settings: Framework Preset = Next.js (auto-detected)
- [ ] Configure domain (or use default `*.vercel.app`)

### 3. Deploy
- Push to main branch → Vercel auto-deploys
- Or manual: `npx vercel --prod`
- Monitor build in Vercel Dashboard

### 4. Post-Deployment Verification
- [ ] CI-Lauf des Merge-Commits auf `main` ist grün: `gh run list --branch main --limit 1`. Der Branch-Lauf hat den Merge-Commit selbst nie gesehen, und eine rote CI auf `main` fällt sonst leicht wochenlang niemandem auf. Rot heißt: sofort melden und beheben, auch wenn die Produktion oberflächlich läuft. Um Actions-Kosten zu sparen, überspringt der Lauf auf `main` seine teuren Jobs (`scripts/ci-schon-geprueft.sh`), wenn der Code schon auf dem Sammelzweig grün geprüft wurde und sich nur Doku unterscheidet: grün mit dem Job „Schon geprüft?“ und übersprungenen übrigen Jobs ist dort der Normalfall und zählt als bestanden. Läuft er stattdessen voll, ist `main` vom geprüften Stand abgewichen; dann genau hinsehen, warum.
- [ ] Production URL loads correctly
- [ ] Deployed feature works as expected
- [ ] Database connections work (if applicable)
- [ ] Authentication flows work (if applicable)
- [ ] No errors in browser console
- [ ] No errors in Vercel function logs

### 5. Production-Ready Essentials

For first deployment, guide the user through these setup guides:

**Error Tracking (5 min):** See [error-tracking.md](../../../docs/production/error-tracking.md)
**Security Headers (copy-paste):** See [security-headers.md](../../../docs/production/security-headers.md)
**Performance Check:** See [performance.md](../../../docs/production/performance.md)
**Database Optimization:** See [database-optimization.md](../../../docs/production/database-optimization.md)
**Rate Limiting (optional):** See [rate-limiting.md](../../../docs/production/rate-limiting.md)

### 6. Post-Deployment Bookkeeping
- **Draft a changelog entry** (only if the project keeps an in-app changelog, e.g. `src/lib/changelog-data.ts`, see below) from the feature spec being deployed. Do this before the git tag so it ships in the same deploy.
- **Anleitung prüfen (falls das Projekt eine In-App-Hilfe führt, z. B. `src/lib/help-content.ts`):** Hat das Feature eine sichtbare Änderung für die Nutzer (neuer Menüpunkt, neuer Knopf, neuer Ablauf, umbenanntes Feld), prüfen, ob die Hilfe sie erklären muss oder einen alten Namen nennt. Im Zweifel den Projektinhaber fragen, zusammen mit dem Changelog-Entwurf. Grund: Ohne diesen Schritt gehen Funktionen live, von denen die Anleitung nichts weiß.
- **Pflichtdokumentation fortschreiben (falls vorhanden):** Führt das Projekt eine versionierte Dokumentation, die einen Ablauf beschreibt (etwa eine Verfahrens- oder Compliance-Dokumentation), und ändert der Deploy diesen Ablauf, eine neue Fassung anlegen statt eine frühere zu ändern, und den Text vom Projektinhaber freigeben lassen.
- Update feature spec: Add deployment section with production URL and date
- Update `features/INDEX.md`: Set status to **Deployed**
- Create git tag: `git tag -a v1.X.0-PROJ-X -m "Deploy PROJ-X: [Feature Name]"`
- Push tag: `git push origin v1.X.0-PROJ-X`

#### Changelog Entry (optional, e.g. a dashboard card "Letzte Änderungen")
If the project has an in-app changelog backed by a static array such as `src/lib/changelog-data.ts` (maintained by the deploy step, not a DB table), for every deploy:

0. **Nutzer-Effekt prüfen (erst entscheiden, ob überhaupt ein sichtbarer Eintrag entsteht):** Das Changelog zeigt nur Änderungen mit echtem Effekt für die Nutzer. Rein interne Arbeit — Admin-/Platform-Operator-Werkzeuge, unsichtbare Infrastruktur/Migrationen, reine Test-/CI-/Dev-Fixes — gehört **nicht** in den sichtbaren Feed: entweder gar keinen Eintrag anlegen oder den Eintrag mit `userFacing: false` als Historie führen (er wird dann nicht gerendert). **Im Zweifel nachfragen:** Ist unklar, ob die Änderung für die Nutzer sichtbar ist, frag den Nutzer explizit, ob sie im Changelog erscheinen soll — bevor du schreibst.
1. Draft a `ChangelogEntry` from the spec being deployed:
   - `id`: next sequential `changelog-N`
   - `date`: today, format `TT.MM.JJJJ`
   - `title`: short, user-facing feature name (not the PROJ-X filename)
   - `category`: infer — new feature spec with no prior deploy → `Neu`; a `/refine` addition to an already-deployed feature → `Verbesserung`; work explicitly framed as a bug fix → `Fehlerbehebung`. Default to `Verbesserung` if unclear.
   - `details`: 2 concise, benefit-oriented bullets in the style of existing entries (not acceptance-criteria wording)
   - `userFacing`: bei rein internen Änderungen auf `false` setzen; bei sichtbaren Änderungen weglassen (Default = sichtbar).
2. **Show the draft to the user and get confirmation/edits** before writing (human-in-the-loop — do not write silently).
3. Once confirmed, insert it at the **start** of the `CHANGELOG_DATA` array in `src/lib/changelog-data.ts` (array order is the display order, newest first — IDs are just keys, not a sort key).

## Common Issues

### Build fails on Vercel but works locally
- Check Node.js version (Vercel may use different version)
- Ensure all dependencies are in package.json (not just devDependencies)
- Review Vercel build logs for specific error

### Environment variables not available
- Verify vars are set in Vercel Dashboard (Settings → Environment Variables)
- Client-side vars need `NEXT_PUBLIC_` prefix
- Redeploy after adding new env vars (they don't apply retroactively)

### Database connection errors
- Verify Supabase URL and anon key in Vercel env vars
- Check RLS policies allow the operations being attempted
- Verify Supabase project is not paused (free tier pauses after inactivity)

## Rollback Instructions
If production is broken:
1. **Immediate:** Vercel Dashboard → Deployments → Click "..." on previous working deployment → "Promote to Production"
2. **Fix locally:** Debug the issue, `npm run build`, commit, push
3. Vercel auto-deploys the fix

## Full Deployment Checklist
- [ ] Pre-deployment checks all pass
- [ ] Testreparaturen aus dem Volllauf von einem frischen Prüfer gegengelesen
- [ ] CI grün auf dem Feature-Branch — vor dem Merge nach `main`
- [ ] CI grün auf `main` — nach dem Merge
- [ ] Vercel build successful
- [ ] Production URL loads and works
- [ ] Feature tested in production environment
- [ ] No console errors, no Vercel log errors
- [ ] Error tracking setup (Sentry or alternative)
- [ ] Security headers configured in next.config
- [ ] Lighthouse score checked (target > 90)
- [ ] Feature spec updated with deployment info
- [ ] Versionierte Pflichtdokumentation betroffen? Dann neue Fassung (falls das Projekt eine führt)
- [ ] `features/INDEX.md` updated to Deployed
- [ ] Git tag created and pushed
- [ ] User has verified production deployment

## Git Commit
```
deploy(PROJ-X): Deploy [feature name] to production

- Production URL: https://your-app.vercel.app
- Deployed: YYYY-MM-DD
```
