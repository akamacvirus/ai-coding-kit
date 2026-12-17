# Feature Index

> Central tracking for all features. Updated by skills automatically.

> **Kurzübersicht:** [BOARD.md](BOARD.md) zeigt nur die offenen Features, gruppiert nach dem nächsten Schritt (wird aus dieser Datei erzeugt, `npm run board`). Oder im Chat `/help` fragen.

## Status Legend
- **Roadmap** - `/init` done, feature identified in feature map, no spec file yet
- **Planned** - `/write-spec` done, full spec written, architecture not yet designed
- **Architected** - `/architecture` done, tech design approved, ready to build
- **In Progress** - `/frontend` or `/backend` active or completed, not yet in QA
- **In Review** - `/qa` active, testing in progress
- **Approved** - `/qa` passed, no critical/high bugs, ready to deploy
- **Deployed** - `/deploy` done, live in production
- **Obsolet** - wird nicht gebaut; das Problem hat sich anderweitig erledigt. Die Spec bleibt als Historie stehen, mit Begründung im Kopf

## Spalte „Spec": Was hinter dem Link steckt

| Linktext | Dokument | Bedeutung |
|----------|----------|-----------|
| **Spec** | `features/PROJ-<n>-*.md` | Vollständige Feature-Spec nach dem Template. Pflicht ab Status Planned |
| **Review** | `docs/ux-reviews/…` | Ein UX-Review, dessen Befunde direkt umgesetzt werden, ohne eigene Spec |
| **Backlog** | `docs/qa/e2e-testsuite-backlog.md` | Aufgaben an der Testsuite, gesammelt statt in Einzel-Specs |
| **Befund** | `docs/qa/…` | Ein Befund aus einer Prüfung, der zum Feature wurde, aber noch keine Spec hat |
| **—** | keins | Roadmap-Idee aus `/init` oder aus einem Gespräch, noch ohne Dokument |

## Features

> **Ordnung der Tabelle:** sortiert nach Status in der Reihenfolge Deployed → Approved → In Review → In Progress → Architected → Planned → Roadmap → Obsolet, innerhalb eines Status aufsteigend nach ID. Beim Statuswechsel wandert die Zeile in die passende Gruppe. Die Spalte „Feature" enthält nur Name, einen Halbsatz und bei Deployed das Live-Datum (`— live seit TT.MM.`); der Werdegang steht in der Spec.

| ID | Feature | Priority | Status | Spec | Dependencies | Created |
|----|---------|----------|--------|------|--------------|---------|

<!-- Add features above this line -->

## Next Available ID: PROJ-1

**Vor jeder Vergabe prüfen:** `git branch --all` und `grep -rn "PROJ-<n>" docs/ features/ .claude/`. Eine ID gilt erst als vergeben, wenn sie auf `main` steht. Vergaben passieren aber auch in Dokumenten und auf Branches, die `main` nie erreichen; deshalb die freie Nummer unmittelbar vor der Vergabe neu prüfen.

### Vergabeprotokoll

| ID | Datum | Anlass |
|----|-------|--------|
