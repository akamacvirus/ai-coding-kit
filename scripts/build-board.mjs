#!/usr/bin/env node
// Erzeugt features/BOARD.md aus features/INDEX.md: eine kurze Übersicht der
// offenen Features, gruppiert nach dem nächsten Schritt im Arbeitsablauf.
// Die INDEX.md bleibt die einzige Quelle; BOARD.md wird nie von Hand gepflegt
// und ist nicht versioniert (.gitignore), damit Zweige nicht darüber stolpern.
//
// Aufruf: npm run board

import { readFileSync, writeFileSync } from 'node:fs'
import { dirname, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

export const COLUMNS = [
  { key: 'approved', status: 'Approved', title: 'Bereit zum Deploy', next: '`/deploy` (über den Sammelzweig)' },
  { key: 'review', status: 'In Review', title: 'In QA', next: '`/qa` fertigstellen' },
  { key: 'progress', status: 'In Progress', title: 'In Arbeit', next: '`/frontend` bzw. `/backend` fertigstellen, dann `/qa`' },
  { key: 'architected', status: 'Architected', title: 'Bereit zum Bauen', next: '`/ux-review-expert`, dann `/refine`, dann `/frontend`' },
  { key: 'planned', status: 'Planned', title: 'Braucht Architektur', next: '`/architecture`' },
  { key: 'roadmap', status: 'Roadmap', title: 'Braucht Spec', next: '`/write-spec`' },
]

const PRIORITY_ORDER = { P0: 0, P1: 1, P2: 2 }
const WAIT_PATTERN = /(Vor `\/write-spec`[^.;]*|erst nach[^.;]*|Sinnvoll erst[^.;]*|erst wenn[^.;]*)/i
const MAX_NAME = 70

/** Zerlegt eine Tabellenzeile in Zellen, ohne an `|` in Backticks zu scheitern. */
function splitRow(line) {
  const body = line.trim().replace(/^\|/, '').replace(/\|$/, '')
  const cells = []
  let cur = ''
  let inCode = false
  for (const ch of body) {
    if (ch === '`') inCode = !inCode
    if (ch === '|' && !inCode) {
      cells.push(cur.trim())
      cur = ''
    } else cur += ch
  }
  cells.push(cur.trim())
  return cells
}

/** Liest die Feature-Tabelle (Abschnitt „## Features“) aus der INDEX.md. */
export function parseIndex(markdown) {
  const lines = markdown.split('\n')
  const start = lines.findIndex((l) => /^## Features\b/.test(l))
  if (start === -1) throw new Error('Abschnitt „## Features“ nicht gefunden')
  const features = []
  for (let i = start + 1; i < lines.length; i++) {
    const line = lines[i]
    if (/^## /.test(line)) break
    if (!/^\| PROJ-\d+ \|/.test(line)) continue
    const cells = splitRow(line)
    if (cells.length < 7) continue
    const [id, text, priority, status, spec, , created] = cells
    features.push({ id, num: Number(id.slice(5)), text, priority, status, spec, created })
  }
  return features
}

/** Kurzname: Text bis zur ersten Klammer, zum Gedankenstrich oder Satzende, gekürzt. */
export function shortName(text) {
  let name = text.replace(/~~/g, '')
  const cut = name.search(/ \(| — |; |\. /)
  if (cut > 0) name = name.slice(0, cut)
  name = name.trim().replace(/\.$/, '')
  if (name.length > MAX_NAME) name = name.slice(0, MAX_NAME - 1).trimEnd() + '…'
  return name
}

/** Hinweis, wenn ein Roadmap-Eintrag ausdrücklich auf etwas wartet. */
export function waitHint(text) {
  const m = text.match(WAIT_PATTERN)
  if (!m) return null
  const hint = m[1].trim()
  return hint.length > 90 ? hint.slice(0, 89).trimEnd() + '…' : hint
}

/** Jüngstes „live seit TT.MM.“ bzw. Fix-Datum einer Deployed-Zeile als sortierbare Zahl. */
export function liveSortKey(feature) {
  const year = Number(feature.created.slice(0, 4)) || 0
  const createdMonth = Number(feature.created.slice(5, 7)) || 1
  const m = feature.text.match(/live seit (\d{2})\.(\d{2})\./)
  if (!m) return 0
  const day = Number(m[1])
  const month = Number(m[2])
  const y = month < createdMonth ? year + 1 : year
  return y * 10000 + month * 100 + day
}

function specCell(spec) {
  return spec && spec !== '—' ? spec : '—'
}

function row(f) {
  return `| ${f.id} | ${shortName(f.text)} | ${f.priority} | ${specCell(f.spec)} |`
}

export function groupFeatures(features) {
  const groups = Object.fromEntries(COLUMNS.map((c) => [c.key, []]))
  for (const f of features) {
    const col = COLUMNS.find((c) => c.status === f.status)
    if (col) groups[col.key].push(f)
  }
  for (const key of Object.keys(groups)) {
    groups[key].sort((a, b) => {
      if (key === 'roadmap') {
        const wa = waitHint(a.text) ? 1 : 0
        const wb = waitHint(b.text) ? 1 : 0
        if (wa !== wb) return wa - wb
      }
      const pa = PRIORITY_ORDER[a.priority] ?? 9
      const pb = PRIORITY_ORDER[b.priority] ?? 9
      return pa - pb || a.num - b.num
    })
  }
  const deployed = features
    .filter((f) => f.status === 'Deployed')
    .sort((a, b) => liveSortKey(b) - liveSortKey(a) || b.num - a.num)
    .slice(0, 5)
  return { groups, deployed }
}

export function renderBoard(features, today = new Date()) {
  const { groups, deployed } = groupFeatures(features)
  const date = today.toLocaleDateString('de-DE', { day: '2-digit', month: '2-digit', year: 'numeric' })
  const out = []
  out.push('# Feature-Board')
  out.push('')
  out.push(`> Automatisch erzeugt aus [INDEX.md](INDEX.md) am ${date}. Nicht von Hand ändern, sondern \`npm run board\`.`)
  out.push('> Zeigt nur offene Features, sortiert nach dem nächsten Schritt. Gilt für den Stand des aktuellen Zweigs.')
  out.push('')
  const summary = COLUMNS.filter((c) => groups[c.key].length > 0)
    .map((c) => `${c.title}: **${groups[c.key].length}**`)
    .join(' · ')
  out.push(summary || 'Keine offenen Features.')
  out.push('')
  for (const col of COLUMNS) {
    const items = groups[col.key]
    if (items.length === 0) continue
    out.push(`## ${col.title} (${items.length})`)
    out.push('')
    out.push(`Nächster Schritt: ${col.next}`)
    out.push('')
    const ready = items.filter((f) => col.key !== 'roadmap' || !waitHint(f.text))
    const waiting = items.filter((f) => col.key === 'roadmap' && waitHint(f.text))
    out.push('| ID | Feature | Prio | Doku |')
    out.push('|----|---------|------|------|')
    for (const f of ready) out.push(row(f))
    out.push('')
    if (waiting.length > 0) {
      out.push(`### Wartet noch auf etwas (${waiting.length})`)
      out.push('')
      out.push('| ID | Feature | Prio | Wartet auf |')
      out.push('|----|---------|------|------------|')
      for (const f of waiting) out.push(`| ${f.id} | ${shortName(f.text)} | ${f.priority} | ${waitHint(f.text)} |`)
      out.push('')
    }
  }
  if (deployed.length > 0) {
    out.push('## Zuletzt live')
    out.push('')
    out.push('| ID | Feature | live seit |')
    out.push('|----|---------|-----------|')
    for (const f of deployed) {
      const m = f.text.match(/live seit (\d{2}\.\d{2}\.)/)
      out.push(`| ${f.id} | ${shortName(f.text)} | ${m ? m[1] : '—'} |`)
    }
    out.push('')
  }
  return out.join('\n')
}

const isMain = process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)
if (isMain) {
  const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
  const indexPath = process.argv[2] ? resolve(process.argv[2]) : resolve(root, 'features/INDEX.md')
  const boardPath = resolve(root, 'features/BOARD.md')
  const board = renderBoard(parseIndex(readFileSync(indexPath, 'utf8')))
  writeFileSync(boardPath, board)
  console.log('features/BOARD.md aktualisiert')
}
