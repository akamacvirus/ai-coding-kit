---
name: autopilot
description: Baut ein freigegebenes Feature am Stück von der Architektur bis zur bestandenen QA (Architektur, UX-Review, Befunde in die Spec, Frontend, Backend, QA durch einen frischen Agenten, Reparatur). Hält nur bei echten Produktfragen an. Nichts erreicht die Live-App, die Live-DB oder GitHub; alles Lokale ist über eine Startmarke und eine DB-Sicherung zurückholbar.
argument-hint: "PROJ-X"
user-invocable: true
disable-model-invocation: true
---

# Autopilot: Architektur bis QA am Stück

## Wozu
Der normale Ablauf hat rund acht Freigaben. Die meisten sind Weiterklick-Punkte ohne fachliche Entscheidung. Der Autopilot fasst `/architecture`, `/ux-review-expert`, `/refine`, `/frontend`, `/backend` und `/qa` zu **einem** Lauf zusammen. Der Projektinhaber gibt vorher die Spec frei und nimmt hinterher das Ergebnis ab; `/deploy` bleibt ein eigener Schritt mit seiner Freigabe.

## Die drei Sicherungen (nicht verhandelbar)
1. **Nichts erreicht den Live-Betrieb.** Der Wächter `.claude/hooks/autopilot-guard.sh` lehnt, solange `.claude/autopilot.lock` existiert, jeden Befehl ab, der die Live-DB, die Produktion, Vercel, weitere live geschaltete Dienste (Liste oben im Wächter) oder GitHub (auch `git push` des eigenen Zweigs: jeder Push baut eine Vercel-Vorschau gegen die Live-DB) erreicht, dazu Merge, Wechsel auf `main`, `reset --hard`, das Beenden fremder Prozesse und das direkte Starten des Servers (lädt die echten Schlüssel aus `.env.local`). Eine Sperre ist ein **Haltepunkt**, nie ein Anlass für einen Umweg.
2. **Alles Lokale ist zurückholbar.** Start nur mit sauberem Arbeitsstand, Startmarke `autopilot/PROJ-X/start-…` als Git-Tag, Sicherung der lokalen DB unter `.autopilot/`, Commit nach jeder Phase.
3. **Die QA prüft ein frischer Agent**, nicht der Kontext, der gebaut hat.

## Start

### 0. Voraussetzungen prüfen (jede einzelne, sonst anhalten und sagen, was fehlt)
- Argument ist eine PROJ-ID; die Spec `features/PROJ-X-*.md` existiert, Status **Planned** (oder Architected, dann Phase 1 überspringen)
- Der Wächter ist eingetragen: `jq -r '.hooks.PreToolUse[]?.hooks[]?.command' .claude/settings.json | grep -q autopilot-guard`. Fehlt er, **nicht starten**: Der Projektinhaber muss ihn eintragen (Anleitung in `docs/runbooks/autopilot.md`)
- Arbeitsstand sauber (`git status --porcelain` leer)
- Lokale Supabase läuft (`npm run db:status`, sonst `npm run db:start`), sonst gäbe es keine DB-Sicherung
- Offene Fragen in der Spec (`- [ ]` unter Open Questions): Ist eine davon eine Produktfrage, die das Bauen verändert, **vor** dem Start per AskUserQuestion klären

### 1. Lauf anlegen
```bash
bash scripts/autopilot.sh start PROJ-X <kurz-slug>   # auf main: legt feat/proj-x-<slug> an
```
Steht man schon auf dem Feature-Zweig zur Spec, ohne Slug. Danach ist die Sperre aktiv.

**Selbsttest des Wächters, sofort danach:** `git push --dry-run origin HEAD` muss mit `AUTOPILOT-SPERRE` abgelehnt werden. Geht der Befehl durch, ist der Wächter nicht aktiv: `bash scripts/autopilot.sh end`, Lauf abbrechen, dem Projektinhaber Bescheid geben.

### 2. Laufprotokoll in der Spec anlegen
Am Ende der Spec einen Abschnitt anlegen. Annahmen und Haltepunkte kommen **sofort** hinein, die Häkchen nach jeder Phase. Er ist zugleich der Wiedereinstieg nach einer Kontext-Verdichtung: Was nur im Gespräch steht, kann danach verloren sein.
```markdown
## Autopilot-Lauf (TT.MM.JJJJ)
Startmarke: `autopilot/PROJ-X/start-…` · DB-Sicherung: `.autopilot/…/lokale-db.dump`

- [ ] Architektur · [ ] UX-Review · [ ] Befunde in der Spec · [ ] Frontend · [ ] Backend · [ ] QA · [ ] Reparatur (Runde 0/2)

### Annahmen
| # | Frage | Gewählt | Warum (ein Satz) | Phase |

### Haltepunkte
(Rückfragen an den Projektinhaber und gesperrte Befehle, mit Antwort)

### Zur Freigabe vor dem Deploy
(jede Änderung an RLS, Auth, Routenschutz in `src/proxy.ts`, neue Umgebungsvariablen; siehe `.claude/rules/security.md`)
```

## Phasen
Jede Phase liest die zugehörige Skill-Datei und folgt ihr, mit dem Abschnitt **„Im Autopilot-Modus"** darin. Grundsätze für alle Phasen:
- **Keine Freigabe-Fragen.** Wo der Skill fragt „passt das?", weitermachen.
- **Kleine Fragen selbst entscheiden:** die Variante, die der Skill oder die Spec empfiehlt, sonst die, die zu bestehenden Mustern im Code passt. Jede solche Entscheidung kommt **im selben Arbeitsschritt, in dem sie fällt**, als Zeile in „Annahmen", bevor Code nach ihr geschrieben wird. Nie am Phasenende sammeln.
- **Nach einer Kontext-Verdichtung zuerst das Laufprotokoll lesen.** Die Annahmen dort gelten; eine davon nur ändern, wenn der Code sie widerlegt, und dann als neue Zeile mit Verweis auf die alte.
- **Nach jeder Phase committen** (Commit-Format aus dem Skill), Häkchen im Laufprotokoll setzen.
- Tracking-Pflichten der Skills (Spec, `features/INDEX.md`, UX-Review-INDEX) gelten unverändert.
- **Text in Dateien (Laufprotokoll, Spec, Berichte) mit Edit oder Write schreiben, nicht per Shell.** Der Wächter prüft jeden Shell-Befehl als Ganzes; steht ein gesperrter Befehlsname im Text eines Python- oder Bash-Skripts, sperrt er. Nur Text, der per `cat > datei <<'EOF'` in eine Datei geht, prüft er nicht mit.
- Lokale Datenbank lesen: `npx supabase db query -f <datei>` ist erlaubt (läuft ohne Zusatz lokal); alles mit `--remote` oder `--linked` sperrt der Wächter.

### Phase 1: Architektur
`.claude/skills/architecture/SKILL.md` lesen und befolgen. INDEX auf **Architected**.

### Phase 2: UX-Review (frischer Agent)
Ein Unter-Agent (`subagent_type: general-purpose`, **im Vordergrund**, `run_in_background: false`) liest `.claude/skills/ux-review-expert/SKILL.md` und macht das volle Review zu Spec und Tech Design: Review-Datei unter `docs/ux-reviews/`, Teil A und B von `docs/ux-reviews/INDEX.md`. Er schreibt keine Spec-Änderungen. Den Bericht nicht weiterreichen.

### Phase 3: Befunde in die Spec (statt `/refine`-Interview)
Je Befund:
- klare Verbesserung → Abnahmekriterium (Angenommen/Wenn/Dann) oder Edge Case in der Spec, Marke im Review `➡️ PROJ-X (In Progress)`; nach dem Bauen `✅ Erledigt (TT.MM.)`
- Low ohne Nutzen für dieses Feature → `➖ Entfallen` mit Grund, oder `⬜ Offen` stehen lassen (dann in Teil B)
- verlangt eine **Produktentscheidung** (was ein Endnutzer sieht, was eine Rolle darf, was gespeichert wird) → Haltepunkt
Die Bilanzregel aus `.claude/rules/general.md` muss danach stimmen (Zahl der `⬜ Offen` = Einträge in Teil B).

### Phase 4 und 5: Frontend, Backend
`.claude/skills/frontend/SKILL.md` bzw. `.claude/skills/backend/SKILL.md` befolgen, Reihenfolge wie im Tech Design. INDEX auf **In Progress**. Migrationen nur als Datei in `supabase/migrations/` und nur **lokal** anwenden (`npx supabase migration up` oder `npm run db:reset`). `npm test`, `npm run lint` und `npx tsc --noEmit` müssen grün sein, bevor die QA startet.

### Phase 6: QA in Etappen (je ein frischer Agent)
Nie als ein langer Block: Ein QA-Lauf in einem Stück läuft leicht über eine Stunde ohne erkennbaren Stand, und bricht er ab, geht sein Bericht verloren. Die QA läuft deshalb in **Etappen mit Zeitbudget**, jede mit einem frischen Unter-Agenten (`subagent_type: general-purpose`, im **Hintergrund**; der Agent „QA Engineer" ist auf 30 Schritte begrenzt):

| Etappe | Inhalt | Budget |
|---|---|---|
| 1 | Code- und Sicherheitsprüfung ohne Browser (Migrationen, RLS, Routen, Abgleich mit den Abnahmekriterien, `npm test`, `tsc`, `lint`) | 20 Min |
| 2 | Browser- und Datenbank-Tests nach Tier (neue Specs schreiben, betroffene Specs laufen lassen, Handy-Breite) | 25 Min |
| Nachprüfung | nach jeder Reparaturrunde, Tier TARGETED (Phase 7) | 15 Min |

Für jede Etappe:
1. Den Projektinhaber mit einem Satz informieren, welche Etappe startet und wie lange sie höchstens dauert.
2. Aufpasser starten: Monitor mit `bash scripts/qa-watch.sh <Budget>`. Er meldet Befunde, rote Tests, Sperren und das Etappenende und warnt bei 5 Minuten ohne neue Zeile oder bei Überzeit. Bei einer Warnung: Meldung im Chat plus PushNotification, dann entscheiden (abwarten, Agent per SendMessage nach dem Stand fragen, oder abbrechen und mit dem Gesicherten neu starten). Andere Zeilen nicht in den Chat übertragen; der Projektinhaber liest bei Bedarf selbst mit (`tail -f logs/qa-protokoll.txt`).
3. Prompt sinngemäß: „Lies `.claude/skills/qa/SKILL.md`, Abschnitt ‚Im Autopilot-Modus', für `features/PROJ-X-*.md`, Etappe <n>: <Inhalt>. Zeitbudget <n> Minuten. Du hast den Code nicht geschrieben; prüfe ihn, als ob er fremd wäre. Die Befunde früherer Etappen stehen in `logs/qa-etappe*.md`, melde sie nicht noch einmal." Den Ergebnisbericht schreibt der Agent nach `logs/qa-etappe<n>.md`, die Schlussantwort ist kurz und deutsch.
4. Nach der Etappe: 2 bis 3 Sätze für den Projektinhaber (was geprüft, was gefunden, nächster Schritt). Dann die nächste Etappe.

Vor der ersten Etappe mit Datenbank- oder Browser-Tests im Chat ankündigen, dass die lokale Datenbank neu aufgesetzt wird und lokale Testdaten des Projektinhabers danach weg sind (Regel in `.claude/rules/testing.md`). Der Unter-Agent kann das nicht selbst, deshalb steht es im Satz zum Etappenstart.

`logs/` ist von Git ausgenommen und vom Wächter nicht gesperrt. **Nie `.autopilot/` als Ablage für Protokolle wählen**: Der Wächter schützt dort die DB-Sicherung und sperrt jedes Schreiben. Zu Beginn der QA `logs/qa-protokoll.txt` leeren, damit nur der aktuelle Lauf darin steht. Nach der letzten Etappe trägt der Hauptlauf das Ergebnis aller Etappen in die Spec ein (QA Test Results, Abnahmekriterien abhaken).

### Phase 7: Reparatur (höchstens zwei Runden)
Kritische und hohe Fehler beheben (nach Frontend- bzw. Backend-Skill), committen, dann **Nachprüfung als eigene Etappe** wie in Phase 6 (frischer Agent, Tier TARGETED auf die Reparatur, die Spec bleibt Maßstab); wurden dabei bestehende Tests geändert, steht im Prompt der Nachprüfung ausdrücklich, dass sie jede Teständerung nach `.claude/rules/testing.md`, Abschnitt „Testreparaturen unabhängig prüfen“, beurteilt). Mittlere Fehler beheben, wenn es klein ist; sonst in der Spec stehen lassen und im Bericht nennen. Nach der zweiten Runde noch kritisch oder hoch → Haltepunkt.

## Haltepunkte
Anhalten heißt: **AskUserQuestion** mit einer Frage, die ohne Vorwissen verständlich ist (der Projektinhaber ist kein Developer; Entwurfstexte wörtlich in den Fragetext, `preview` und Chat-Text direkt davor sieht er nicht). Empfohlene Antwort zuerst. Nach der Antwort weiterlaufen und sie unter „Haltepunkte" festhalten.

Anhalten bei:
- einer **Produktfrage** ohne Antwort in Spec, PRD oder bestehendem Verhalten
- einer Änderung an **RLS, Mandantentrennung, Auth oder Routenschutz**, die über Spec und Tech Design hinausgeht. Was die Spec vorsieht, wird gebaut und kommt unter „Zur Freigabe vor dem Deploy"
- einer **Sperre des Wächters**
- **Port 3000 und 3100 belegt**, wenn E2E laufen soll: einmal fragen, ob der Server auf 3000 beendet werden darf; der Autopilot beendet ihn nie selbst. Ist nur 3000 belegt (meist der Dev-Server des Projektinhabers), ist das **kein** Haltepunkt: die QA testet mit `E2E_PORT=3100` auf eigenem Server. E2E wird nie stillschweigend ausgelassen
- QA nach zwei Reparaturrunden nicht bestanden
- wenn das Feature **geteilt** werden müsste oder eine **neue PROJ-ID** braucht (Vergabe verlangt einen Push auf `main`)
- wenn eine Annahme zwei Mal korrigiert werden musste (Zeichen, dass die Spec nicht trägt)

Nicht anhalten bei: Wortwahl in der Oberfläche (Design-System und bestehende Texte sind Maßstab), Komponentenwahl, Dateistruktur, Testauswahl.

## Ende
1. Laufprotokoll vervollständigen. INDEX steht auf **Approved** (QA bestanden) oder **In Review** (nicht bestanden).
2. Letzter Commit, dann `bash scripts/autopilot.sh end`.
3. Bericht im Chat, Deutsch, für einen Nicht-Developer:
   - zuerst ein „⚠️ Risiko"-Block, falls etwas Daten oder die tägliche Arbeit der Nutzer gefährden kann
   - 3 bis 5 Sätze: was gebaut wurde, ob die QA bestanden ist, wie viele Annahmen getroffen wurden (die zwei wichtigsten in je einem Halbsatz)
   - **Was du jetzt tust** als nummerierte Schritte: (1) lokal ansehen, mit Adresse und Klickweg, (2) Annahmen in der Spec unter „Autopilot-Lauf" überfliegen, (3) Punkte unter „Zur Freigabe vor dem Deploy" bestätigen, (4) `/deploy` starten
   - **Rückweg**, falls dir das Ergebnis nicht gefällt: `git switch main` (der Zweig bleibt liegen) und `bash scripts/autopilot.sh restore-db <Sicherung>`
4. Nie selbst `/deploy` starten, nie pushen, nie mergen.

## Wiedereinstieg nach einer Unterbrechung
`bash scripts/autopilot.sh status` und den Abschnitt „Autopilot-Lauf" der Spec lesen, `git log --oneline` seit der Startmarke ansehen, bei der ersten offenen Phase weitermachen. Nie einen zweiten Lauf starten, solange die Sperrdatei liegt.
