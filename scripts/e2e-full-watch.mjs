#!/usr/bin/env node
/**
 * Verfolgt einen mit `scripts/e2e-full-start.mjs` gestarteten Volllauf und
 * gibt in Abständen eine kurze Zeile aus, statt der rohen Playwright-Ausgabe.
 *
 * Gedacht für den Chat: Jede ausgegebene Zeile ist ein Zwischenstand, den der
 * Projektinhaber lesen kann, ohne die Testausgabe zu kennen. Ausgegeben wird:
 *
 *   - alle SCHRITT Tests eine Fortschrittszeile (bestanden, rot, Laufzeit),
 *   - jeder rote Test sofort, mit Datei und Namen,
 *   - während Aufbau und Build alle 60 s ein Lebenszeichen,
 *   - am Ende die Zusammenfassung und der Exit-Code.
 *
 * Beendet sich, sobald die Statusdatei `done` meldet. Exit-Code ist der des
 * Volllaufs, damit ein Aufrufer Rot und Grün unterscheiden kann.
 *
 * Aufruf: npm run test:e2e:full:watch  [-- --schritt=100]
 */
import { existsSync, readFileSync, statSync } from 'node:fs'
import { resolve } from 'node:path'

const LOG = resolve('.e2e-full', 'run.log')
const STATUS = resolve('.e2e-full', 'run.status')
const SCHRITT = Number((process.argv.find((a) => a.startsWith('--schritt=')) ?? '').split('=')[1] || 200)
const TAKT_MS = 5_000
const LEBENSZEICHEN_MS = 60_000

if (!existsSync(STATUS)) {
  console.error('Kein Volllauf gestartet. Zuerst: npm run test:e2e:full:bg')
  process.exit(2)
}

const ZEILE_OK = /^\s+✓\s+\d+\s+\[/
const ZEILE_ROT = /^\s+✘\s+\d+\s+\[(?<projekt>[^\]]+)\]\s+›\s+(?<datei>tests\/[^:]+):\d+:\d+\s+›\s+(?<name>.*?)\s*(\(retry #\d+\))?\s*\(\d+(\.\d+)?m?s\)\s*$/
const ZEILE_ENDE = /^\s+\d+\s+(passed|failed|flaky|skipped)\b/

const startZeit = Date.now()
let gelesen = 0
let rest = ''
let ok = 0
let rot = 0
let naechsteMarke = SCHRITT
let letztesLebenszeichen = Date.now()
let phase = 'Aufbau (Datenbank zurücksetzen, Produktions-Build)'
const zusammenfassung = []

function minuten() {
  return Math.round((Date.now() - startZeit) / 60_000)
}

function verarbeite(zeile) {
  if (ZEILE_OK.test(zeile)) {
    ok += 1
  } else if (ZEILE_ROT.test(zeile)) {
    rot += 1
    const m = zeile.match(ZEILE_ROT).groups
    const wiederholung = /retry #/.test(zeile) ? ' (Wiederholung)' : ''
    console.log(`ROT${wiederholung}: ${m.datei} › ${m.name} [${m.projekt}]`)
  } else if (ZEILE_ENDE.test(zeile)) {
    zusammenfassung.push(zeile.trim())
    return
  } else {
    if (/Compiled|Creating an optimized production build|Generating static pages/.test(zeile)) {
      phase = 'Produktions-Build'
    } else if (/Running \d+ tests? using/.test(zeile)) {
      phase = zeile.trim()
      console.log(`Tests laufen: ${phase}`)
    } else if (/supabase db reset|Resetting|Applying migration/.test(zeile)) {
      phase = 'Datenbank wird zurückgesetzt'
    }
    return
  }
  letztesLebenszeichen = Date.now()
  if (ok + rot >= naechsteMarke) {
    naechsteMarke += SCHRITT
    console.log(`${ok + rot} Tests durch, ${ok} grün, ${rot} rot, ${minuten()} min`)
  }
}

function lesen() {
  if (!existsSync(LOG)) return
  const groesse = statSync(LOG).size
  if (groesse <= gelesen) return
  const buf = readFileSync(LOG)
  const neu = buf.subarray(gelesen).toString('utf8')
  gelesen = groesse
  const zeilen = (rest + neu).split('\n')
  rest = zeilen.pop() ?? ''
  for (const z of zeilen) verarbeite(z)
}

function zustand() {
  // Kurz fehlende Datei (etwa mitten im Schreiben) nicht als Absturz werten.
  try {
    const [z, ...r] = readFileSync(STATUS, 'utf8').trim().split(' ')
    return { zustand: z, rest: r }
  } catch {
    return { zustand: 'unbekannt', rest: [] }
  }
}

console.log(`Verfolge den Volllauf, Zwischenstand alle ${SCHRITT} Tests.`)

const timer = setInterval(() => {
  lesen()
  const s = zustand()
  if (s.zustand === 'done') {
    lesen()
    if (rest) verarbeite(rest)
    clearInterval(timer)
    const code = Number(s.rest[0])
    console.log(`Fertig nach ${minuten()} min: ${zusammenfassung.join(', ') || `${ok} grün, ${rot} rot`}`)
    console.log(code === 0 ? 'ERGEBNIS: grün' : `ERGEBNIS: rot (Exit ${code})`)
    process.exit(code)
  }
  if (Date.now() - letztesLebenszeichen > LEBENSZEICHEN_MS) {
    letztesLebenszeichen = Date.now()
    console.log(`Läuft noch (${phase}), ${minuten()} min`)
  }
}, TAKT_MS)
