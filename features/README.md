# Feature Specifications

Dieser Ordner enthält detaillierte Feature Specs vom Requirements Engineer.

## Übersichten
- `INDEX.md`: die verbindliche Liste aller Features mit Status (wird von den Skills gepflegt)
- `BOARD.md`: kurze Übersicht der offenen Features, sortiert nach dem nächsten Schritt. Wird aus `INDEX.md` erzeugt (`npm run board`), nicht von Hand ändern

## Naming Convention
`PROJ-X-feature-name.md`

Beispiele:
- `PROJ-1-user-authentication.md`
- `PROJ-2-kanban-board.md`
- `PROJ-3-file-attachments.md`

## Was gehört in eine Feature Spec?

### 1. User Stories
Beschreibe, was der User tun möchte:
```markdown
Als [User-Typ] möchte ich [Aktion] um [Ziel zu erreichen]
```

### 2. Acceptance Criteria
Konkrete, testbare Kriterien:
```markdown
- [ ] User kann Email + Passwort eingeben
- [ ] Passwort muss mindestens 8 Zeichen lang sein
- [ ] Nach Registration wird User automatisch eingeloggt
```

### 3. Edge Cases
Was passiert bei unerwarteten Situationen:
```markdown
- Was passiert bei doppelter Email?
- Was passiert bei Netzwerkfehler?
- Was passiert bei gleichzeitigen Edits?
```

### 4. Tech Design (vom Solution Architect)
```markdown
## Database Schema
CREATE TABLE tasks (...);

## Component Architecture
ProjectDashboard
├── ProjectList
│   └── ProjectCard
```

### 5. QA Test Results (vom QA Engineer)
Am Ende des Feature-Dokuments fügt QA die Test-Ergebnisse hinzu:
```markdown
---

## QA Test Results

**Tested:** 2025-01-12
**App URL:** http://localhost:3000

### Acceptance Criteria Status
- [x] AC-1: User kann Email + Passwort eingeben
- [x] AC-2: Passwort mindestens 8 Zeichen
- [ ] ❌ BUG: Doppelte Email wird nicht abgelehnt

### Bugs Found
**BUG-1: Doppelte Email-Registrierung**
- **Severity:** High
- **Steps to Reproduce:** 1. Register with email, 2. Try again with same email
- **Expected:** Error message
- **Actual:** Silent failure
```

### 6. Deployment Status (vom DevOps Engineer)
```markdown
---

## Deployment

**Status:** ✅ Deployed
**Deployed:** 2025-01-13
**Production URL:** https://your-app.vercel.app
**Git Tag:** v1.0.0-PROJ-1
```

## Workflow

1. **Requirements Engineer** erstellt Feature Spec
2. **User** reviewed Spec und gibt Feedback
3. **Solution Architect** fügt Tech-Design hinzu
4. **User** approved finales Design
5. **Frontend/Backend Devs** implementieren (dokumentiert via Git Commits)
6. **QA Engineer** testet und fügt Test-Ergebnisse zum Feature-Dokument hinzu
7. **DevOps** deployed und fügt Deployment-Status zum Feature-Dokument hinzu

## Status-Tracking

Feature-Status wird direkt im Feature-Dokument getrackt, im Kopf der Datei (Vorlage: `.claude/skills/write-spec/template.md`):
```markdown
# PROJ-1: Feature Name

## Status: Planned
**Created:** 2025-01-12
**Last Updated:** 2025-01-12 (kurzer Anlass, z. B. „QA bestanden" oder „live in Produktion")
```

`Last Updated` wird bei jedem Skill-Durchlauf (Architektur, Bauen, QA, Deploy, Nachträge) mitgezogen. Der Status muss mit der Spalte in `INDEX.md` übereinstimmen.

**Status-Bedeutung** (dieselbe Liste wie in `.claude/rules/general.md`):
- Roadmap – nach `/init`: Feature erkannt, noch keine Spec-Datei
- Planned – nach `/write-spec`: Spec geschrieben, Architektur offen
- Architected – nach `/architecture`: Tech Design freigegeben, baubereit
- In Progress – `/frontend` oder `/backend` läuft oder ist fertig, noch nicht in QA
- In Review – `/qa` läuft
- Approved – `/qa` bestanden, keine kritischen oder hohen Befunde, bereit zum Deploy
- Deployed – nach `/deploy`: live in Produktion
- Obsolet – wird nicht gebaut, das Problem hat sich anderweitig erledigt; die Spec bleibt als Historie mit Begründung im Kopf

**Linktexte in der Spalte „Spec" von `INDEX.md`:** „Spec" ist die vollständige Feature-Spec in diesem Ordner. „Review", „Backlog", „Befund" und „Konzept" verweisen auf Herkunftsdokumente unter `docs/`, die bis zum `/write-spec` als einzige Beschreibung dienen; die Legende steht oben in `INDEX.md`.

**Was in `INDEX.md` steht und was in die Spec gehört:** Die Zeile in `INDEX.md` trägt nur Name, einen Halbsatz und bei Deployed das Live-Datum. Werdegang, Testzahlen, Befunde, Migrationen und Git-Tags stehen ausschließlich hier in der Spec (Implementation Notes, QA Test Results, Deployment).

**Git als Single Source of Truth:**
- Alle Implementierungs-Details sind in Git Commits
- `git log --grep="PROJ-1"` zeigt alle Änderungen für dieses Feature
- Keine separate FEATURE_CHANGELOG.md nötig!
