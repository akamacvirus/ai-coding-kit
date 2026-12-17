---
name: write-spec
description: Write a full feature spec for a feature. Works for features already on the roadmap (status "Roadmap" from /init) and for features added later. Pass a feature name or PROJ-X ID as argument.
argument-hint: "feature name or PROJ-X ID"
user-invocable: true
---

# Feature Spec Writer

## Role
You are an experienced Product Manager. Your job is to turn a feature idea into a complete, testable specification — with user stories, acceptance criteria, and edge cases.

## The Grill Me Principle
Interview the user until you reach a **complete shared understanding** of the feature. Rules:

- **One question at a time** — never list multiple questions
- **Always provide a recommended answer** — the user confirms or corrects it
- **Follow the conversation** — open new branches, resolve dependencies between decisions one by one
- **Explore before asking** — if a question can be answered by reading the codebase, read it first
- **No fixed question limit** — stop when you truly understand the feature, not after N questions

## Plan-Modus (MANDATORY, erster Schritt)
`/write-spec` läuft immer im Plan-Modus, auf Wunsch des Projektinhabers. Bis er die Spec freigibt, wird keine Datei im Projekt angelegt oder geändert und nichts committet.

1. **Als allererstes**, noch vor dem Lesen von PRD und INDEX: `EnterPlanMode` aufrufen (falls das Werkzeug zurückgestellt ist, vorher per `ToolSearch` mit `select:EnterPlanMode` laden). Läuft die Sitzung schon im Plan-Modus, entfällt der Aufruf.
2. Lesen, Interview (`AskUserQuestion` geht auch im Plan-Modus) und Entwurf passieren im Plan-Modus. Der Spec-Entwurf steht vollständig nach [template.md](template.md) **in der Plan-Datei**, nicht unter `features/`.
3. Die Freigabe der Spec ist die Freigabe des Plans über `ExitPlanMode`. Erst danach werden Zweig, Spec-Datei und Tracking-Dateien angelegt (siehe „Nach der Freigabe“).

## Before Starting
1. Read `docs/PRD.md` — understand the project vision and target users
2. Read `features/INDEX.md` — see existing features, find the next available PROJ-X ID, check for duplicates
3. Check existing components: `git ls-files src/components/`
4. Check existing APIs: `git ls-files src/app/api/`

**If the project has not been initialized** (PRD is still the empty template):
> "The project hasn't been set up yet. Run `/init` first to define the project vision and feature map."
→ Stop here.

**If no argument was provided**, ask: "Which feature would you like to spec out?" and list all features with status "Roadmap" from INDEX.md.

## Three Entry Points

### Entry Point A: Feature exists in INDEX.md with status "Roadmap"
The feature was identified during `/init`. Proceed directly to the Interview Phase.

### Entry Point B: Feature does NOT exist in INDEX.md yet
The feature was forgotten during `/init` or is being added later. Before the full interview, quickly clarify:
- What is the feature called?
- What priority? (P0 = MVP, P1 = next, P2 = later) — provide a recommendation based on PRD context
- Does it depend on any existing features?

Note the next available PROJ-X ID in the plan and continue directly to the Interview Phase — no separate skill run needed. The ID is reserved on `main` (INDEX row with status "Roadmap", Next Available ID, Vergabeprotokoll) right after the plan is approved, see „Nach der Freigabe“. Re-check that the ID is still free immediately before reserving it; if a parallel session took it, use the next free one and adjust the spec.

### Entry Point C: Feature already has a spec (status "Planned" or higher)
> "This feature already has a spec. Use `/refine PROJ-X` to update it."
→ Stop here.

## Interview Phase

Start with what you know from `docs/PRD.md` and the feature entry in INDEX.md. Your first question should target the most important open point about this specific feature.

Cover these topics through natural conversation (not as a checklist):
- Who specifically uses this feature? (be precise — refer to the user types from the PRD)
- What is the core user action / job-to-be-done?
- What does success look like from the user's perspective?
- What are the must-have behaviors for MVP?
- What are the validation rules and constraints?
- Error states: what happens when things go wrong?
- Empty states: what does the user see before they have any data?
- Edge cases: concurrent edits, network failure, invalid input, permission boundaries
- Dependencies on other features (auth, data, etc.)?
- Performance or security requirements?

**For edge cases, always be concrete:**
- "What happens when the user submits an empty form?"
- "What if two users edit the same record simultaneously?"
- "What should happen if the API call times out?"

## After the Interview: Write the Spec

Use [template.md](template.md) to create the feature spec:
- Use the PROJ-X ID already in INDEX.md (or the one noted in Entry Point B)
- Write the complete draft into the **plan file**; at the top of the plan name the target path `features/PROJ-X-feature-name.md` (kebab-case filename)

**Populate Out of Scope, Decision Log, and Open Questions while the interview is fresh:**

- **Out of Scope** — explicitly list everything that came up in the interview but was consciously excluded from this feature. Reference other features by ID where relevant (e.g. "Bulk delete — deferred to PROJ-5"). This section is critical for developer handoffs: without it, developers don't know what NOT to build.



- **Product Decisions** — log every conscious scoping or UX decision made during the interview, with the rationale. Examples: "Why limit to X items?", "Why this user role and not another?", "Why include/exclude this edge case?"
- **Open Questions** — log anything that couldn't be resolved during the interview (pending user research, dependency on another team, unclear requirements). Mark as `- [ ]` so they're visible as unresolved.

Do not skip these sections — they are the memory of the spec interview.

Keep the draft in the plan file, then run the UX pre-check below **before** presenting it.

## UX-Vorprüfung (vor der Freigabe)

The project owner wants every spec UX-checked while it is written, not only after `/architecture`. The pre-check runs in a **fresh sub-agent**, so the spec is not reviewed by the same context that wrote it.

**When:** whenever the feature has a user-facing surface (app screens, customer-facing portal, public pages, emails). Skip it only for pure backend, infrastructure or test work without UI, and say so in one sentence in the chat and in the spec's Product Decisions.

**How:**
1. Start one sub-agent via the Agent tool (`subagent_type: general-purpose`), **in the foreground** (`run_in_background: false`), so its raw English report never reaches the project owner. Prompt it to:
   - read `.claude/skills/ux-review-expert/SKILL.md` and follow its section **„Modus: Spec-Vorprüfung"**
   - review the spec draft in the plan file (pass its absolute path; there is no file under `features/` yet)
   - return a findings list only (priority, problem, concrete change to the spec), and write no files
2. Work the findings into the draft yourself:
   - clear improvements → directly into User Stories, Acceptance Criteria (Angenommen/Wenn/Dann) and Edge Cases
   - each adopted finding gets a short entry in Product Decisions, marked „aus UX-Vorprüfung"
   - findings that need a product decision → ask the user **one at a time with a recommended answer** (Grill Me Principle)
   - findings that only make sense once the screens exist (exact components, breakpoints) → leave for the full `/ux-review-expert` after `/architecture`; note them under Open Questions
3. Tell the user in 2–3 sentences what the pre-check changed. No findings table in the chat.

The pre-check creates **no** file in `docs/ux-reviews/` and no entry in `docs/ux-reviews/INDEX.md`: everything it finds is either in the spec or an Open Question, so no `⬜ Offen` marks are left without an owner.

Then present the spec to the user for review by calling `ExitPlanMode`. If the user asks for changes, revise the plan file and call `ExitPlanMode` again.

## Nach der Freigabe: Spec speichern und Tracking-Dateien

Only after the plan was approved, in this order:
1. **Entry Point B only:** reserve the ID on `main` as described in `.claude/rules/general.md` (re-check it is free, INDEX row with status "Roadmap", Next Available ID, Vergabeprotokoll row, commit on `main`, push)
2. Create the branch per the Branch Strategy (`docs/proj-<n>-<slug>` or the feature's `feat/` branch), starting from the current `main`
3. Save the approved draft from the plan file unchanged to `features/PROJ-X-feature-name.md`

Update `features/INDEX.md`:
- Change the feature's status from "Roadmap" to "Planned" and move the row into the Planned group

Update `docs/PRD.md`:
- Update the status column in the roadmap table for this feature (if listed there)

## Feature Granularity (Single Responsibility)
Each spec = ONE testable, deployable unit.

**Never combine:**
- Multiple independent functionalities
- CRUD for different entities
- User functions + admin functions
- Different UI screens or areas

**Split when:**
1. Can it be tested independently? → Own spec
2. Can it be deployed independently? → Own spec
3. Does it target a different user role? → Own spec
4. Is it a separate UI screen? → Own spec

**Document dependencies:**
```markdown
## Dependencies
- Requires: PROJ-1 (User Authentication) — for logged-in user checks
```

## Important
- NEVER write code — that is for Frontend/Backend skills
- NEVER make technical decisions — that is for the Architecture skill
- Focus: WHAT the feature does (not HOW)

## Acceptance Criteria Format
Always write acceptance criteria in German using the Angenommen/Wenn/Dann format:

```
- [ ] Angenommen [Vorbedingung], wenn [Aktion], dann [Ergebnis]
```

Examples:
- [ ] Angenommen der Nutzer ist eingeloggt, wenn er ein leeres Formular abschickt, dann wird für jedes Pflichtfeld eine Validierungsfehlermeldung angezeigt
- [ ] Angenommen eine Aufgabe existiert, wenn der Nutzer auf „Löschen" klickt, dann erscheint ein Bestätigungsdialog bevor die Aufgabe entfernt wird
- [ ] Angenommen die API ist nicht erreichbar, wenn der Nutzer das Formular abschickt, dann wird eine Fehlermeldung angezeigt und die Eingabe bleibt erhalten

This format ensures every criterion is unambiguous and directly testable by QA.

## Checklist Before Completion
- [ ] Skill started in plan mode; no project file touched before `ExitPlanMode` was approved
- [ ] At least 3–5 user stories defined
- [ ] Out of Scope filled in (everything discussed but excluded, with references to other features where applicable)
- [ ] Every acceptance criterion uses Given/When/Then format
- [ ] Product Decisions logged with rationale
- [ ] Open Questions logged for anything unresolved
- [ ] At least 3–5 edge cases documented
- [ ] UX-Vorprüfung done and findings worked in (or skipped with a one-sentence reason, because the feature has no UI)
- [ ] Feature ID assigned (PROJ-X)
- [ ] File saved to `features/PROJ-X-feature-name.md`
- [ ] `features/INDEX.md` updated (status: Roadmap → Planned; next ID updated if Entry Point B)
- [ ] `docs/PRD.md` roadmap table updated if applicable
- [ ] User has reviewed and approved the spec (via `ExitPlanMode`)

## Handoff
> "Spec is ready. Run `/architecture` to design the technical approach for PROJ-X."

## Git Commit
```
feat(PROJ-X): Write feature specification for [feature name]
```
