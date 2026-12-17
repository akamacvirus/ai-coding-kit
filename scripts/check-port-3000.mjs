#!/usr/bin/env node
/**
 * Vorabprüfung für `npm run test:e2e:full`.
 *
 * Der Volllauf startet seinen eigenen Server gegen den Produktions-Build und
 * übernimmt bewusst keinen fremden auf Port 3000 — sonst misst er den
 * Dev-Server statt des gebauten Stands und erbt dessen Umgebung samt echtem
 * Mail-API-Key (siehe playwright.config.ts).
 *
 * Ohne diese Prüfung fällt das erst nach `db:reset` und `next build` auf, also
 * nach gut zwei Minuten, und die Meldung lautet dann nur „port already used".
 * Hier bricht es in einer Sekunde ab und sagt, wer den Port hält und wie man
 * ihn freibekommt.
 */
import { execFileSync } from 'node:child_process'

// Mit E2E_PORT (etwa 3100) prüft das Skript diesen Port; der
// Lauf startet dort seinen eigenen Server neben dem Dev-Server auf 3000.
const PORT = Number(process.env.E2E_PORT ?? 3000)

function belegtVon() {
  try {
    // -sTCP:LISTEN: nur der lauschende Prozess, nicht jede offene Verbindung.
    const roh = execFileSync('lsof', ['-nP', `-iTCP:${PORT}`, '-sTCP:LISTEN', '-F', 'pcn'], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore'],
    })
    const prozesse = new Map()
    let pid = null
    for (const zeile of roh.split('\n')) {
      if (zeile.startsWith('p')) pid = zeile.slice(1)
      else if (zeile.startsWith('c') && pid) prozesse.set(pid, zeile.slice(1))
    }
    return [...prozesse].map(([id, name]) => ({ pid: id, name }))
  } catch {
    // lsof liefert Exit-Code 1, wenn nichts gefunden wurde — das ist der Normalfall.
    return []
  }
}

const treffer = belegtVon()

if (treffer.length === 0) {
  process.exit(0)
}

// Keine Backticks in diesen Text: Die Meldung ist selbst ein Template-Literal,
// ein Backtick darin würde sie beenden.
const liste = treffer.map((p) => `  • ${p.name} (PID ${p.pid})`).join('\n')
const pids = treffer.map((p) => p.pid).join(' ')

console.error(`
❌ Port ${PORT} ist belegt — der Volllauf würde den falschen Server messen.

Dort läuft gerade:
${liste}

Der Volllauf baut die App neu und startet dafür einen eigenen Server. Läuft
schon einer, testet Playwright dessen Stand statt des frisch gebauten, und das
mit dessen Umgebung, also samt echtem Mail-Versand.

So geht es weiter, eines davon:

  1. Auf eigenem Port testen, der Server auf 3000 bleibt stehen:
       E2E_PORT=3100 npm run test:e2e:full
  2. Den Server in dem Terminal beenden, in dem er gestartet wurde (Strg+C).
  3. Oder von hier aus beenden:
       kill ${pids}

Danach den Volllauf erneut starten:
       npm run test:e2e:full

Für den gezielten Lauf einer einzelnen Datei musst du gar nichts beenden, der
darf einen laufenden Dev-Server mitbenutzen:
       npm run test:e2e:scoped -- tests/PROJ-X-name.spec.ts
`)

process.exit(1)
