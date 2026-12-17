# Autopilot: ein Feature am Stück bauen lassen

Ablauf für Claude: `.claude/skills/autopilot/SKILL.md`.

## Was er tut
Nach deiner Freigabe der Spec baut `/autopilot PROJ-X` das Feature von der Architektur bis zur bestandenen QA, ohne Zwischenfreigaben. Am Ende bekommst du einen Bericht: was gebaut ist, welche kleinen Entscheidungen Claude selbst getroffen hat („Annahmen"), was du dir lokal ansehen solltest. Danach startest du wie gewohnt `/deploy`.

Er hält nur an, wenn er eine Produktfrage hat, wenn eine Sicherheitsregel über die Spec hinaus geändert werden müsste, wenn der Wächter etwas gesperrt hat, wenn dein Dev-Server den Testlauf blockiert, oder wenn die QA nach zwei Reparaturrunden noch rot ist.

## Was er nie tut
Nichts davon geht, solange ein Lauf aktiv ist. Ein Wächter sperrt es technisch, nicht nur per Anweisung:
- nichts an der Live-Datenbank, an Vercel, der Produktion oder anderen live geschalteten Diensten (Liste oben in `.claude/hooks/autopilot-guard.sh`)
- nichts hochladen (`git push`), auch nicht den eigenen Zweig, denn jeder Push baut bei Vercel eine Vorschau, die an der Live-Datenbank hängt
- nicht mergen, nicht auf `main` wechseln oder committen, keine Arbeit verwerfen
- deinen Dev-Server nicht beenden, den Server nicht selbst starten (er würde mit den echten Schlüsseln aus `.env.local` laufen, etwa echte Mails verschicken)
- bei externen Diensten (Sentry, Notion, Gmail usw.) nur lesen

## Einmalig einrichten (machst du, Claude darf es nicht)
Claude darf seine eigenen Schutzregeln nicht selbst eintragen. Deshalb:

1. Öffne in VS Code die Datei `.claude/settings.json`.
2. Suche die Zeile `"hooks": {`.
3. Füge direkt darunter diesen Block ein (inklusive Komma am Ende):
   ```json
       "PreToolUse": [
         {
           "matcher": "Bash|Edit|Write|MultiEdit|NotebookEdit|mcp__.*",
           "hooks": [
             { "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/autopilot-guard.sh\"", "timeout": 10 }
           ]
         }
       ],
   ```
4. Speichern. Ohne diesen Eintrag weigert sich `/autopilot` zu starten.
5. Oben in `.claude/hooks/autopilot-guard.sh` den Abschnitt „PROJEKTEINSTELLUNGEN“ anpassen: die eigene Produktions-Domain unter `LIVE_HOSTS` ergänzen, dazu Hosts, CLIs und npm-Skripte weiterer Dienste mit echten Konten (etwa Zahlungs- oder Mail-Anbieter).

Außerhalb eines Laufs tut der Wächter nichts; deine normale Arbeit mit Claude ändert sich nicht.

**Nach jeder Änderung am Wächter:** `bash scripts/test-autopilot-guard.sh` prüft erlaubte und gesperrte Befehle in einem Wegwerf-Ordner. Der Test deckt unter anderem ab: beide Live-Optionen des Supabase-Werkzeugs (`--remote` seit Version 3, vorher `--linked`), lesende Abfragen an die lokale Datenbank und Text, der per `cat` in eine Datei geht (gilt nicht als Befehl). Kommt eine neue Sperre dazu, gehört ein Testfall dazu.

## Die QA mitlesen

Die QA läuft in Etappen mit Zeitbudget (Code und Sicherheit, dann Browser-Tests, nach Reparaturen eine Nachprüfung). Im Chat siehst du nur, wann eine Etappe beginnt und endet, dazu Befunde und Warnungen. Bleibt eine Etappe 5 Minuten ohne Fortschritt stehen oder überschreitet sie ihr Zeitbudget, meldet sich Claude im Chat und am Handy.

Wenn du selbst nachsehen willst:
1. Terminal im Projektordner öffnen.
2. `tail -f logs/qa-protokoll.txt` eingeben. Jede Zeile ist ein Schritt des Prüfers, mit Uhrzeit.
3. Mit `Strg + C` beendest du das Mitlesen. Die Prüfung läuft davon unberührt weiter.

Die ausführlichen Berichte je Etappe liegen daneben als `logs/qa-etappe1.md` usw. Der Ordner `logs/` wird nie hochgeladen.

## Zurückdrehen, wenn dir das Ergebnis nicht gefällt
Der Bericht nennt Startmarke und Sicherung. Im Terminal:

1. `git switch main`. Du bist zurück auf dem Stand vor dem Lauf. Der Zweig des Autopiloten bleibt liegen, bis du ihn löschst.
2. `bash scripts/autopilot.sh restore-db .autopilot/PROJ-X-…/lokale-db.dump` — die lokale Datenbank steht wieder wie vorher (Neuaufbau, dann Sicherung einspielen; dauert etwa eine Minute).

Vor dem ersten echten Lauf lohnt eine Probe: Sicherung, Neuaufbau und Wiederherstellung einmal durchspielen und Zeilenzahlen der Tabellen vorher und nachher vergleichen.

Hängt ein Lauf, ohne dass Claude noch arbeitet: `bash scripts/autopilot.sh status` zeigt ihn, `bash scripts/autopilot.sh end` hebt die Sperre auf.
