# Projektname

> Kurzbeschreibung des Produkts in einem Satz. Wird von `/init` ersetzt.

## Tech Stack

- **Framework:** Next.js 16 (App Router), TypeScript
- **Styling:** Tailwind CSS + shadcn/ui (copy-paste components)
- **Backend:** Supabase (PostgreSQL + Auth + Storage), lokal über die Supabase CLI
- **Deployment:** Vercel
- **Validation:** Zod + react-hook-form
- **State:** React useState / Context API
- **Tests:** Vitest (Unit), Playwright (E2E)

## Project Structure

```
src/
  app/              Pages (Next.js App Router)
  components/
    ui/             shadcn/ui components (NEVER recreate these)
  hooks/            Custom React hooks
  lib/              Utilities (supabase.ts, utils.ts)
features/           Feature specifications (PROJ-X-name.md)
  INDEX.md          Feature status overview (einzige Statusquelle)
  BOARD.md          Kurzübersicht, erzeugt aus INDEX.md (npm run board)
docs/
  PRD.md            Product Requirements Document
  design-system.md  Farben, Schrift, Komponentenregeln
  ux-reviews/       UX-Reviews und deren Nachverfolgung (INDEX.md)
  qa/               Testsuite-Backlog und Prüfberichte
  runbooks/         Anleitungen (Autopilot, RLS-Abgleich)
  production/       Production guides (Sentry, security, performance)
tests/              Playwright E2E tests (PROJ-X-name.spec.ts)
scripts/            Board, Autopilot, E2E-Volllauf, Git-Hooks
```

## Development Workflow

1. `/init` - Initialize the project: PRD + feature map (run once at the start)
2. `/write-spec` - Create a full feature spec for one feature (includes a UX pre-check of the draft by a fresh sub-agent, findings go straight into the spec)
3. `/architecture` - Design tech architecture (PM-friendly, no code)
4. `/ux-review-expert` - Full UX review of spec + tech design (screens, components, responsive), then `/refine` to take the findings into the spec
5. `/frontend` - Build UI components (shadcn/ui first!)
6. `/backend` - Build APIs, database, RLS policies
7. `/qa` - Test against acceptance criteria + security audit
8. `/deploy` - Deploy to Vercel + production-ready checks

Use `/refine PROJ-X` at any point to revisit and improve an existing feature spec. `/help` zeigt, wo das Projekt steht und was als Nächstes dran ist.

**Abkürzung `/autopilot PROJ-X`:** führt Schritt 3 bis 7 nach freigegebener Spec am Stück aus und meldet sich mit einem Abnahmebericht. Ein Wächter sperrt dabei alles, was Live-App, Live-DB oder GitHub erreicht; Startmarke und DB-Sicherung machen den Lauf lokal rückgängig. `/deploy` bleibt eigener Schritt. Details: `docs/runbooks/autopilot.md`.

## Feature Tracking

All features tracked in `features/INDEX.md`. Every skill reads it at start and updates it when done. Feature specs live in `features/PROJ-X-name.md`.

UX-Review-Befunde werden in `docs/ux-reviews/INDEX.md` nachgehalten: Teil A listet alle Reviews, Teil B die noch offenen Befunde. Den Status je Befund trägt das Review selbst in seiner Tabelle `Implementation Roadmap`. Wer einen Befund umsetzt, pflegt beides mit (Regeln in `.claude/rules/general.md`).

## Kommunikation mit dem Projektinhaber

Der Projektinhaber ist **kein Developer**. Das gilt für jede Antwort und jeden Skill:

- **Antworten im Chat: 3-5 Sätze.** Ergebnis zuerst. Keine Herleitungen, keine Belegtabellen, keine Aufzählung aller Prüfschritte. Details nur auf Nachfrage.
- **Fachbegriffe** vermeiden oder in einem Halbsatz erklären.
- **Was er selbst tun muss**, kommt separat als nummerierte Schritt-für-Schritt-Anleitung.
- **Specs:** Entscheidungen in ein bis zwei Sätzen begründen. Keine ausufernden Decision-Log-Passagen.
- **Berichte von Unter-Agenten NIE unverändert durchreichen.** Rechercheergebnisse aus `/qa`, `/deploy` oder Explore-Agenten sind für Entwickler geschrieben (Dateipfade, Zeilennummern, SQL). In den Chat kommt nur die Schlussfolgerung in 3-5 Sätzen; die technischen Details gehören in die Spec-Datei oder werden verworfen.
- **Kommunikation in Deutsch.** Kommunikationssprache im Chat ist Deutsch.
- **Deutsche Nutzertexte** (UI, Mails, Changelog): keine Gedankenstriche, stattdessen Komma oder Punkt.

### Risiken ungefragt melden (MANDATORY)

Alles, was das Produkt gefährden oder die Nutzbarkeit der App einschränken kann, wird **explizit** gemeldet, auch wenn es nicht zur aktuellen Aufgabe gehört und auch wenn niemand danach gefragt hat.

- Warnung **an den Anfang** der Antwort, als eigener Block „⚠️ Risiko", nicht ans Ende.
- Immer drei Punkte, je ein bis zwei Sätze: **Was** kann passieren, **wen** trifft es, **was** ist zu tun.
- Besonders: Datenverlust, Mandantentrennung (fremde Nutzer sehen fremde Daten), Auth und Rechte, Migrationen auf der Live-DB, Lücken im Regressionsschutz, alles was Nutzer am Arbeiten hindert.
- Die Kürze-Regel oben gilt weiter. Knapp heißt nicht, das Risiko wegzulassen.

## Key Conventions

- **Feature IDs:** PROJ-1, PROJ-2, etc. (sequential, Vergaberegeln in `.claude/rules/general.md`)
- **Commits:** `feat(PROJ-X): description`, `fix(PROJ-X): description`
- **Branches:** Feature-Arbeit NIE direkt auf `main`, immer `type/proj-<n>-<slug>` (z. B. `feat/proj-3-login`), Merge nach `main` erst nach bestandenem `/qa`
- **Single Responsibility:** One feature per spec file
- **shadcn/ui first:** NEVER create custom versions of installed shadcn components
- **Human-in-the-loop:** All workflows have user approval checkpoints
- **Tests:** Unit tests co-located next to source files (`useHook.test.ts` next to `useHook.ts`). E2E tests in `tests/`.

## Build & Test Commands

```bash
npm run dev                 # Development server (localhost:3000)
npm run build               # Production build
npm run lint                # ESLint
npm test                    # Vitest unit/integration tests
npm run test:e2e            # Playwright E2E tests
npm run test:e2e:scoped     # E2E nur Chromium, einzelne Spec-Dateien
npm run test:e2e:full:bg    # E2E-Volllauf gegen den Produktions-Build, abgekoppelt
npm run test:e2e:full:watch # Fortschritt des Volllaufs
npm run db:start            # Lokale Supabase starten (Docker)
npm run db:reset            # Lokale DB neu aufsetzen (Migrationen + seed.sql)
npm run board               # features/BOARD.md neu erzeugen
```

## Product Context

@docs/PRD.md

## Feature Overview

@features/INDEX.md
