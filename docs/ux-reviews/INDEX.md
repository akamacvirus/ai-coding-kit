# UX-Review-Index

> Zentrale Nachverfolgung aller UX-Reviews. Wird von `/ux-review-expert` beim Speichern eines neuen Reviews und von `/frontend`, `/backend` und `/qa` beim Umsetzen von Befunden mitgepflegt. Vorbild und Gegenstück: `features/INDEX.md`.

## Statusmarken

Jeder Befund in jedem Review trägt in der Spalte „Status" seiner `Implementation Roadmap` eine dieser Marken:

| Marke | Bedeutung |
|---|---|
| `✅ Erledigt (TT.MM.)` | im Code nachgewiesen, Datum des Deploys |
| `✅ Erledigt, abgewandelt` | umgesetzt, aber anders als empfohlen; die Begründung steht in der Fußzeile unter der Tabelle |
| `➡️ PROJ-X (Status)` | in einen eigenen Vorgang überführt, Status aus `features/INDEX.md` |
| `⬜ Offen` | weder umgesetzt noch überführt |
| `➖ Entfallen` | bewusst nicht gebaut; Begründung in der Fußzeile |

Unter jeder Tabelle steht eine Zeile `**Stand TT.MM.JJJJ:** n von m Befunden erledigt, k offen.`

**Prüfregel:** Die Zahl der `⬜ Offen`-Marken über alle Reviews ist immer gleich der Zahl der Befunde in Teil B.

---

## Teil A — Alle Reviews

Neueste zuerst. „Offen" zählt nur die Marke `⬜ Offen`.

| Datum | Review | Bereich | Befunde | Offen |
|---|---|---|---|---|

## Teil B — Offene Befunde

| Review | Befund | Schwere | Kurzbeschreibung |
|---|---|---|---|
