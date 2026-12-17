# AI Coding Kit

> Ein Arbeitssystem für [Claude Code](https://docs.claude.com/en/docs/claude-code), mit dem auch Nicht-Entwickler eine Web-App vom ersten Gedanken bis zum Live-Betrieb bauen: Anforderungen, Architektur, UX-Review, Frontend, Backend, QA und Deploy, jeweils als eigener Skill mit Freigabepunkten.

Stack: Next.js 16 (App Router) · TypeScript · Tailwind + shadcn/ui · Supabase · Vercel · Vitest · Playwright

Das Kit ist aus dem praktischen Einsatz in einem Produktivprojekt entstanden und baut auf dem [AI Coding Starter Kit](#herkunft-und-lizenz) von Alex Sprogis auf. Sprache der Arbeitsabläufe: Deutsch.

---

## Was das Kit gegenüber dem Starter Kit mitbringt

| Baustein | Wozu |
|---|---|
| **Kommunikation mit dem Projektinhaber** | Antworten kurz, auf Deutsch, ohne Fachjargon; Risiken für Daten und Nutzbarkeit werden ungefragt und ganz oben gemeldet (`CLAUDE.md`) |
| **`/write-spec` mit UX-Vorprüfung** | Ein frischer Unter-Agent prüft den Spec-Entwurf, bevor er freigegeben wird |
| **`/ux-review-expert`** | Volles UX-Review nach der Architektur, inkl. Handy, Tablet und Laptop; Befunde werden in `docs/ux-reviews/INDEX.md` bis zur Umsetzung nachgehalten |
| **`/software-architect`, `/software-engineer`** | Beratende Rollen für Architektur- und Code-Fragen außerhalb des Feature-Ablaufs |
| **`/help` und Board** | Zeigt, welches Feature als Nächstes dran ist; `features/BOARD.md` wird automatisch aus `features/INDEX.md` erzeugt |
| **QA-Stufen** | `/qa` wählt SMOKE, TARGETED oder FULL nach Risiko der Änderung; Sicherheitsthemen sind immer FULL |
| **E2E-Volllauf abgekoppelt** | Läuft gegen den Produktions-Build, meldet Fortschritt, weicht auf Port 3100 aus, wenn dein Dev-Server läuft |
| **`/autopilot PROJ-X`** | Architektur bis QA am Stück, mit Wächter, der alles Live (Produktion, Live-DB, GitHub) sperrt, und lokaler Rückholbarkeit |
| **Sammel-Deploy** | Fertige Zweige sammeln sich auf `release/naechster-deploy` und gehen gemeinsam live |
| **Regeln (`.claude/rules/`)** | Branch-Strategie, ID-Vergabe ohne Doppelvergabe, Status-Pflege, Sicherheit, Tests, Frontend, Backend |
| **Hooks** | Lint nach jeder Änderung, Typecheck am Ende jeder Antwort, Board-Neubau, Autopilot-Wächter |
| **Git-Hooks und CI** | Pre-Commit-Prüfung gegen große Dateien, GitHub-Actions-Workflow für Lint, Typecheck, Tests und Build |

---

## Schnellstart für ein neues Projekt

### 1. Kit kopieren

Auf GitHub **„Use this template"** (oder klonen):

```bash
git clone https://github.com/<dein-account>/ai-coding-kit.git mein-projekt
cd mein-projekt
rm -rf .git && git init && git add -A && git commit -m "chore: Start aus dem AI Coding Kit"
npm install
npx playwright install chromium
```

Voraussetzungen: Node 24 (siehe `.nvmrc`), Docker Desktop für die lokale Supabase, Claude Code.

### 2. Lokale Supabase einrichten

```bash
npx supabase init        # legt supabase/config.toml an
npm run db:start         # startet die lokale Datenbank in Docker
cp .env.local.example .env.local   # lokale URL und Schlüssel aus `npm run db:status` eintragen
```

Migrationen gehören nach `supabase/migrations/`, Testkonten für QA und E2E nach `supabase/seed.sql` (läuft bei jedem `npm run db:reset`). Ohne Supabase funktionieren `/qa`-Volllauf und `/autopilot` nicht vollständig, weil beide die lokale Datenbank neu aufsetzen.

### 3. Projekt anlegen

In Claude Code:

```
/init Ich möchte eine App bauen, mit der kleine Teams Aufgaben planen und Fortschritt verfolgen.
```

`/init` fragt dich Schritt für Schritt aus, jeweils mit einer Empfehlung, die du nur bestätigst oder korrigierst. Danach stehen `docs/PRD.md`, die Feature-Liste in `features/INDEX.md` und ein Vorschlag, womit du anfängst.

### 4. Features bauen

```
/write-spec PROJ-1        Spec schreiben (mit UX-Vorprüfung)
/architecture PROJ-1      Technischer Entwurf in Alltagssprache
/ux-review-expert PROJ-1  Volles UX-Review, danach /refine PROJ-1
/frontend PROJ-1          Oberfläche bauen
/backend PROJ-1           Datenbank, APIs, Zugriffsregeln
/qa PROJ-1                Testen und Sicherheitsprüfung
/deploy                   Live stellen
```

Oder nach freigegebener Spec: `/autopilot PROJ-1` und am Ende den Abnahmebericht prüfen. Jeder Skill schlägt den nächsten Schritt vor; `/help` sagt dir jederzeit, wo du stehst.

### 5. Einmalig anpassen

- `CLAUDE.md`: Projektname, Kurzbeschreibung, ggf. Ansprache (Standard: Deutsch, Nicht-Entwickler)
- `.claude/hooks/autopilot-guard.sh`: oben die Live-Ziele deines Projekts eintragen (Produktions-Domain, Supabase-Projekt-Ref), damit der Wächter sie sperrt
- `.claude/settings.json`: Freigaben für Befehle nach Bedarf ergänzen
- `docs/design-system.md`: Farben und Schrift

---

## Aufbau

```
.claude/
  agents/        Unter-Agenten (Frontend, Backend, QA)
  hooks/         Lint, Typecheck, Board, Autopilot-Wächter
  rules/         Projektregeln, automatisch geladen
  skills/        Die Slash-Befehle (/init, /write-spec, …)
  settings.json  Berechtigungen und Hooks
docs/
  PRD.md, design-system.md
  ux-reviews/INDEX.md     Nachverfolgung der UX-Befunde
  qa/e2e-testsuite-backlog.md
  runbooks/               Autopilot, RLS-Abgleich vor Policy-Deploys
  production/             Sentry, Security-Header, Performance, Rate Limiting, Supabase-Advisor
features/
  INDEX.md       Einzige Statusquelle aller Features
  README.md      Aufbau einer Spec
scripts/         Board, Autopilot, E2E-Volllauf, Port-Prüfung, Git-Hooks
src/             Next.js-App mit shadcn/ui-Komponenten
tests/           Playwright-Tests
```

## Befehle

```bash
npm run dev                  # Entwicklungsserver (localhost:3000)
npm run build                # Produktions-Build
npm run lint                 # ESLint
npm test                     # Vitest
npm run test:e2e:scoped      # E2E nur Chromium
npm run test:e2e:full:bg     # E2E-Volllauf abgekoppelt (mit db:reset und Build)
npm run test:e2e:full:watch  # Fortschritt des Volllaufs
npm run db:start | db:reset | db:status | db:stop
npm run board                # features/BOARD.md neu erzeugen
```

## Grundsätze

- **Mensch entscheidet.** Jeder Skill hält an Freigabepunkten an. Merge, Push und Deploy bleiben immer bei dir, auch im Autopilot.
- **`main` ist immer deploy-fähig.** Gearbeitet wird auf `feat/proj-<n>-…`-Zweigen; Merge erst nach bestandener QA und grüner CI.
- **Eine Statusquelle.** `features/INDEX.md` ist verbindlich, alles andere wird daraus erzeugt oder verweist darauf.
- **Nie gegen Live testen.** QA und Autopilot arbeiten gegen die lokale Supabase; Vercel-Previews teilen sich oft die Live-DB und sind deshalb kein Testort.

---

## Herkunft und Lizenz

Basis ist das **AI Coding Starter Kit** von [Alex Sprogis](https://alexsprogis.de) ([YouTube](https://www.youtube.com/@alex.sprogis)), veröffentlicht unter der MIT-Lizenz. Dieses Kit erweitert es um die oben genannten Bausteine und steht ebenfalls unter der MIT-Lizenz, siehe [LICENSE](LICENSE).
