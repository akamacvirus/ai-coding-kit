# E2E-Testsuite: Zustand und offene Punkte

> Bekannte, schon vorher bestehende Fehlschläge und Aufgaben an der Testsuite. `/qa` und `/deploy` lesen diese Datei: Ein roter Test, der hier dokumentiert ist, stammt nicht von der gerade geprüften Änderung. Das muss im QA-Ergebnis trotzdem ausdrücklich stehen.

## Referenzlauf

| Datum | bestanden | fehlgeschlagen | flaky | übersprungen | Dauer |
|---|---|---|---|---|---|

## Bekannte Fehlschläge

| ID | Test | Ursache | Status |
|---|---|---|---|

## So läuft die Suite reproduzierbar

1. Vor jedem Volllauf `npm run db:reset` (macht `npm run test:e2e:full` selbst).
2. Volllauf gegen den Produktions-Build (`npm run test:e2e:full:bg`), nicht gegen `next dev`: der Dev-Server wird unter vielen Tests langsam, Login-Timeouts sind dann kein echter Fehler.
3. Immer `localhost`, nie `127.0.0.1` als Adresse.
4. Ist Port 3000 belegt, mit `E2E_PORT=3100` auf eigenem Port laufen lassen.
