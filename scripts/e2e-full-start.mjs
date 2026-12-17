#!/usr/bin/env node
/**
 * Startet den E2E-Volllauf (`npm run test:e2e:full`) abgekoppelt vom
 * aufrufenden Befehl und kehrt sofort zurück.
 *
 * Warum: Startet ein Skill wie `/qa` den Volllauf als Kind seines Befehls,
 * stirbt der Testprozess mit, sobald der Befehl endet, und übrig bleibt weder
 * Bericht noch Fehlermeldung. Ein abgekoppelter Lauf überlebt das Ende des
 * Befehls, und die zwei Dateien unten machen ihn jederzeit ablesbar:
 *
 *   .e2e-full/run.log     komplette Ausgabe (Playwright-Reporter „list")
 *   .e2e-full/run.status  eine Zeile: `running <pid> <start>` oder
 *                         `done <exitcode> <start> <ende>`
 *
 * Eigenes Verzeichnis, bewusst NICHT `test-results/`: Playwright leert das
 * beim Start und nahm beim ersten Versuch Log und Zustand gleich mit.
 *
 * Den Fortschritt liest `scripts/e2e-full-watch.mjs` daraus vor.
 *
 * Läuft schon ein Volllauf (Status `running` und der Prozess lebt noch), wird
 * kein zweiter gestartet — zwei Läufe teilten sich Port 3000 und die Datenbank.
 */
import { spawn } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { resolve } from 'node:path'

const DIR = resolve('.e2e-full')
const LOG = resolve(DIR, 'run.log')
const STATUS = resolve(DIR, 'run.status')

mkdirSync(DIR, { recursive: true })

function prozessLebt(pid) {
  try {
    process.kill(pid, 0)
    return true
  } catch {
    return false
  }
}

if (existsSync(STATUS)) {
  const [zustand, pid] = readFileSync(STATUS, 'utf8').trim().split(' ')
  if (zustand === 'running' && prozessLebt(Number(pid))) {
    console.error(`Ein Volllauf läuft bereits (PID ${pid}). Fortschritt: npm run test:e2e:full:watch`)
    process.exit(2)
  }
}

const start = new Date().toISOString()
writeFileSync(LOG, `# E2E-Volllauf gestartet ${start}\n`)

// Ein Shell-Wrapper schreibt den Exit-Code, auch wenn dieser Node-Prozess
// längst beendet ist. `detached` + `unref` lösen den Lauf vom Aufrufer.
const wrapper = [
  `npm run test:e2e:full >> "${LOG}" 2>&1`,
  'code=$?',
  `echo "done $code ${start} $(date -u +%Y-%m-%dT%H:%M:%SZ)" > "${STATUS}"`,
  'exit $code',
].join('; ')

const kind = spawn('sh', ['-c', wrapper], {
  detached: true,
  stdio: 'ignore',
  cwd: process.cwd(),
  env: process.env,
})
writeFileSync(STATUS, `running ${kind.pid} ${start}\n`)
kind.unref()

console.log(`E2E-Volllauf gestartet (PID ${kind.pid}).`)
console.log(`Ausgabe:   ${LOG}`)
console.log(`Zustand:   ${STATUS}`)
console.log('Verfolgen: npm run test:e2e:full:watch')
