# General Project Rules

## New Project Detection (MANDATORY)
Before starting ANY work, check if the project has been initialized:
1. Read `docs/PRD.md` - if it still contains placeholder text like "_Describe what you are building_", the project is NOT initialized
2. Read `features/INDEX.md` - if the features table is empty, no features have been defined

**If the project is not initialized:**
- Do NOT write any code or create any components
- Do NOT skip ahead to implementation
- Instead, tell the user: "This project hasn't been set up yet. Let's start by defining what you want to build. Run `/init` with a description of your idea (e.g. `/init I want to build a task management app`)."
- If the user already described their idea in the current message, run `/init` automatically with their description

**If the project is initialized but the user requests a feature not yet in INDEX.md:**
- Guide them to run `/write-spec` first to create the feature spec before any implementation

## Feature Tracking
- All features are tracked in `features/INDEX.md` - read it before starting any work
- Feature specs live in `features/PROJ-X-feature-name.md`
- Feature IDs are sequential: check INDEX.md for the next available number
- Before assigning a new PROJ-ID, additionally check `git branch --all` and `grep -rn "PROJ-<n>" docs/ features/` — IDs get claimed in docs and on unmerged branches, not only in INDEX.md (otherwise the same ID can end up assigned several times)
- **Reserve every newly assigned PROJ-ID on `main` immediately, without asking:** add the INDEX row (status Roadmap), bump `Next Available ID`, add the Vergabeprotokoll row, commit directly on `main` (allowed as INDEX bookkeeping) and push. Then merge `main` into the working branch. An ID only counts as assigned once it is on `main`; a reservation that sits on a feature branch can be handed out a second time by a parallel session
- One feature per spec file (Single Responsibility)
- Never combine multiple independent functionalities in one spec

## Branch Strategy (MANDATORY)
**Niemals ein Feature oder einen Fix direkt auf `main` umsetzen.** `main` ist jederzeit deploy-fähig; Vercel deployt jeden Push auf `main` automatisch.

Vor der ERSTEN Änderung an Code oder Spec:
1. `git branch --show-current` ausführen — steht dort `main`, zuerst einen Branch anlegen
2. `git checkout main && git pull` (vom aktuellen Stand starten)
3. `git checkout -b <type>/proj-<n>-<kurz-slug>` — z. B. `feat/proj-3-passwort-zuruecksetzen`, `fix/proj-7-sidebar-badges`
4. Branch-Typen entsprechen den Commit-Typen: `feat/`, `fix/`, `refactor/`, `test/`, `docs/`, `chore/`

Regeln für den Branch-Lebenszyklus:
- Ein Branch pro PROJ-ID. Niemals zwei Features auf einem Branch mischen
- Commits landen auf dem Feature-Branch, nicht auf `main`
- Merge nach `main` erst, wenn `/qa` bestanden ist (Status **Approved**) **und die CI für den letzten Commit des Branches grün ist** (`gh run watch` auf den Lauf zum Commit-SHA, siehe `/deploy` Pre-Deployment Checks; die CI läuft von selbst nur auf dem Sammelzweig und auf `main`, auf einem Feature-Zweig mit `gh workflow run CI --ref <zweig>` starten) — per Pull Request oder lokal mit `git merge --no-ff`. Ist auf `main` keine Branch Protection eingeschaltet, ist diese Regel die einzige Absicherung
- `/deploy` läuft auf `main` NACH dem Merge; Deploy-Commit und Git-Tag gehören auf `main`
- Branch nach dem Merge löschen (`git branch -d …`, `git push origin --delete …`)
- Ausnahme: reine Doku-Korrekturen (Tippfehler in `docs/`, INDEX-Buchhaltung) dürfen direkt auf `main`

Falls versehentlich schon auf `main` gearbeitet wurde: nicht zurücksetzen, sondern `git checkout -b <branch>` vom aktuellen Stand — nicht committete Änderungen wandern mit — und dort weiterarbeiten.

## Git Conventions
- Commit format: `type(PROJ-X): description`
- Types: feat, fix, refactor, test, docs, deploy, chore
- Branch format: `type/proj-<n>-<slug>` (siehe Branch Strategy oben)
- Check existing features before creating new ones: `ls features/ | grep PROJ-`
- Check existing components before building: `git ls-files src/components/`
- Check existing APIs before building: `git ls-files src/app/api/`

## Human-in-the-Loop
- Always ask for user approval before finalizing deliverables
- **Ausnahme `/autopilot`:** Solange `.claude/autopilot.lock` existiert, entfallen die Freigaben zwischen Architektur und QA. Der Projektinhaber gibt vorher die Spec frei und nimmt hinterher ab; dazwischen hält der Lauf nur an den Haltepunkten in `.claude/skills/autopilot/SKILL.md` (Produktfragen, Sicherheitsänderungen über die Spec hinaus, Sperren des Wächters, QA nach zwei Reparaturrunden rot). Kleinere Entscheidungen trifft er selbst und schreibt sie als „Annahmen" in die Spec. Merge, Push und `/deploy` bleiben immer beim Projektinhaber
- Present options using clear choices rather than open-ended questions
- Never proceed to the next workflow phase without user confirmation

## Status Updates (MANDATORY - Write-Then-Verify)
After completing work on any feature, you MUST update tracking files. Follow this exact sequence:

1. **Read** the feature spec (`features/PROJ-X-*.md`) and `features/INDEX.md` BEFORE editing
2. **Write** your changes using the Edit tool — do NOT just describe what you would write
3. **Re-read** the file AFTER editing to verify the changes are actually present
4. **If changes are missing**, repeat step 2 — never claim updates were made without verifying

**What to update in the feature spec:**
- Status field in the header (Planned → In Progress → In Review → Deployed)
- Implementation notes: what was built, what changed, any deviations from the original spec
- Bug fixes or design changes discovered during implementation

**What to update in `features/INDEX.md`:**
- Feature status column must match the feature spec header
- Valid statuses: Roadmap → Planned → Architected → In Progress → In Review → Approved → Deployed
  - **Roadmap**: after `/init` — feature identified, no spec file yet
  - **Planned**: after `/write-spec`
  - **Architected**: after `/architecture`
  - **In Progress**: after `/frontend` or `/backend` starts
  - **In Review**: after `/qa` starts
  - **Approved**: after `/qa` passes (no critical/high bugs)
  - **Deployed**: after `/deploy`
  - **Obsolet**: will not be built, the problem was solved elsewhere; spec stays as history with the reason in its header
- **Table order:** rows are grouped by status in the order Deployed → Approved → In Review → In Progress → Architected → Planned → Roadmap → Obsolet, ascending by ID within a group. When a status changes, **move the row** into its new group — do not just edit the status cell in place
- **Feature column stays short:** feature name + one clause on what it does + `— live seit TT.MM.` once Deployed. Target under 200 characters. **No** run history, test counts, QA findings, migration numbers, git tags, or per-skill progress notes — all of that belongs in the spec file (Implementation Notes, QA Test Results, Deployment). A follow-up on a Deployed feature gets one keyword with a date in the row (e.g. `; Fix Sortierung der Liste 22.08.`), the details go into the spec
- Rows without a spec file (Roadmap entries, backlog items) may carry a slightly longer problem description, because the row is their only documentation

**`features/BOARD.md` (Kurzübersicht):** wird aus `features/INDEX.md` erzeugt (`npm run board`), nie von Hand bearbeiten. Ein Hook baut sie nach jeder Änderung an der INDEX.md und beim Sitzungsstart neu; sie ist nicht versioniert. Nach einem Zweigwechsel oder Merge außerhalb von Claude `npm run board` aufrufen.

**What to update in `docs/ux-reviews/INDEX.md` (UX-Review findings):**

Whenever work originated from a UX review — the spec names it under "Herkunft"/"Dependencies", or the task came straight out of a review document — the review itself is a tracking file too:
- Set the finding's mark in the review's `Implementation Roadmap` table: `✅ Erledigt (TT.MM.)` · `✅ Erledigt, abgewandelt` (with a half-sentence why, in the footer under the table) · `➡️ PROJ-X (Status)` · `⬜ Offen` · `➖ Entfallen` (with the reason)
- Update the `**Stand TT.MM.JJJJ:** n von m Befunden erledigt, k offen.` line under that table
- Remove the finding from Part B of `docs/ux-reviews/INDEX.md` and correct the counts in Part A
- A finding never just disappears: if it will not be built, it gets `➖ Entfallen` plus a reason, or `➡️ PROJ-X` plus a row in `features/INDEX.md`
- The count of `⬜ Offen` marks across all reviews must always equal the number of findings listed in Part B. That is the check that the bookkeeping is intact

**NEVER do this:**
- Do NOT say "I've updated the feature spec" without actually calling the Edit tool
- Do NOT summarize changes in chat as a substitute for writing them to the file
- Do NOT skip updates because "it's obvious" or "minor"
- Do NOT leave a review's finding on its original mark after building it — the whole point of `docs/ux-reviews/INDEX.md` is that nobody has to re-derive the state from the code

## File Handling
- ALWAYS read a file before modifying it - never assume contents from memory
- After context compaction, re-read files before continuing work
- When unsure about current project state, read `features/INDEX.md` first
- Run `git diff` to verify what has already been changed in this session
- Never guess at import paths, component names, or API routes - verify by reading

## Handoffs Between Skills
- After completing a skill, suggest the next skill to the user
- Format: "Next step: Run `/skillname` to [action]"
- Handoffs are always user-initiated, never automatic
