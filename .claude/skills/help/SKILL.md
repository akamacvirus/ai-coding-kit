---
name: help
description: Zeigt, wo das Projekt steht und welches Feature als Nächstes dran ist (braucht Spec, braucht Architektur, bereit zum Bauen, in QA, bereit zum Deploy). Verwenden bei /help, „was ist dran?“, „Überblick“, „welches Feature als Nächstes?“ oder einer Frage zum Stand eines einzelnen PROJ.
argument-hint: "optional: Frage oder PROJ-ID"
user-invocable: true
---

# Überblick: Was ist dran?

Der Projektinhaber ist kein Developer und verliert bei vielen Features leicht den Überblick. Dieser Skill beantwortet in wenigen Zeilen: Wo stehen wir, was ist als Nächstes dran, mit welchem Befehl. Antwort immer auf Deutsch, ohne Fachjargon, mit „du“.

## Schritt 1: Stand einlesen

1. `npm run board` ausführen. Das erzeugt `features/BOARD.md` frisch aus `features/INDEX.md` (die INDEX.md bleibt die einzige Quelle für den Status).
2. `features/BOARD.md` lesen. Die INDEX.md nur dann zusätzlich lesen, wenn nach einem einzelnen Feature gefragt wird.
3. `git branch --show-current` und `git branch --all` ausführen, um Zweige zu den offenen Features zu sehen. Außerdem prüfen, welche `feat/`- und `fix/`-Zweige schon in `release/naechster-deploy` stecken: `git branch --merged release/naechster-deploy` (nur wenn der Zweig existiert).

Keine Specs einzeln öffnen, keinen Code durchsuchen. Das Board reicht.

## Schritt 2: Empfehlung bilden

Höchstens **drei** Empfehlungen, in dieser Rangfolge:

1. **Bereit zum Deploy** (Approved): Ist der Zweig schon auf `release/naechster-deploy`? Wenn ja: „Sag ‚lass uns deployen‘“. Wenn nein: erst auf den Sammelzweig bringen.
2. **In QA** (In Review): `/qa PROJ-X` fertigstellen.
3. **In Arbeit** (In Progress): den laufenden Schritt fertigstellen (`/frontend`, `/backend`, dann `/qa`).
4. **Bereit zum Bauen** (Architected): `/ux-review-expert PROJ-X`, dann `/refine`, dann `/frontend` (Projektregel: UX-Review nach der Architektur).
5. **Braucht Architektur** (Planned): `/architecture PROJ-X`, höchste Priorität zuerst.
6. **Braucht Spec** (Roadmap): `/write-spec PROJ-X`, P0 vor P1 vor P2. Einträge unter „Wartet noch auf etwas“ nie empfehlen, nur erwähnen, wenn danach gefragt wird.

Mehrere Features im selben Schritt: niedrigere Prioritätsnummer zuerst, bei Gleichstand das ältere.

## Schritt 3: Antwort

Wenn eine Frage oder PROJ-ID mitgegeben wurde, zuerst diese beantworten (Status, nächster Schritt, worauf es wartet), in zwei bis drei Sätzen.

Sonst genau dieses Format, nicht länger:

```
**Stand:** <Zeile mit den Zahlen je Spalte aus BOARD.md>

**Als Nächstes:**
1. PROJ-X <Kurzname>: <was zu tun ist in Alltagssprache> → `<Befehl>`
2. …
3. …

<optional ein Satz zu Auffälligem, z. B. Zweig ohne passenden Status oder Approved-Zweig fehlt auf dem Sammelzweig>

Die ganze Liste: [features/BOARD.md](features/BOARD.md)
```

Keine Tabelle aller Features in den Chat, keine Aufzählung der Prüfschritte. Wenn etwas das Produkt gefährdet (etwa ein Approved-Feature liegt seit Tagen ungemergt, oder ein Zweig hat Änderungen an der Live-DB vor), gehört das als „⚠️ Risiko“-Block an den Anfang (Projektregel).

## Häufige Fragen

- „Welche Befehle gibt es?“ → kurze Liste: `/write-spec`, `/architecture`, `/ux-review-expert`, `/refine PROJ-X`, `/frontend`, `/backend`, `/qa`, `/deploy`, `/autopilot PROJ-X`, `/help`, je ein Halbsatz.
- „Wie lege ich ein neues Feature an?“ → `/write-spec` mit einer Beschreibung in eigenen Worten; die Nummer vergibt der Skill.
- „Warum steht PROJ-X nicht auf dem Board?“ → Es ist live (Deployed) oder obsolet; die INDEX.md nennt das Datum bzw. den Grund.
