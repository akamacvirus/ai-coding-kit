import { describe, expect, it } from 'vitest'
import { groupFeatures, parseIndex, renderBoard, shortName, waitHint } from './build-board.mjs'

const INDEX = `# Feature Index

## Features

| ID | Feature | Priority | Status | Spec | Dependencies | Created |
|----|---------|----------|--------|------|--------------|---------|
| PROJ-1 | Grundgerüst — live seit 01.06. | P0 | Deployed | [Spec](PROJ-1-a.md) | None | 2025-05-28 |
| PROJ-2 | Login (Passwort und Magic Link) — live seit 14.08. | P1 | Deployed | [Spec](PROJ-2-a.md) | None | 2025-05-28 |
| PROJ-3 | Fertig getestet (mit \`a | b\`) | P1 | Approved | [Spec](PROJ-3-a.md) | None | 2025-10-01 |
| PROJ-4 | Gut geplant | P2 | Architected | [Spec](PROJ-4-a.md) | None | 2025-10-01 |
| PROJ-5 | Unwichtig | P2 | Roadmap | — | None | 2025-10-01 |
| PROJ-6 | Wichtig | P1 | Roadmap | — | None | 2025-10-01 |
| PROJ-7 | Wartet (Vor \`/write-spec\` Antworten abwarten) | P1 | Roadmap | — | None | 2025-10-01 |
| PROJ-8 | Weg | P1 | Obsolet | — | None | 2025-10-01 |

## Recommended Build Order

| PROJ-9 | Nicht Teil der Tabelle | P0 | Roadmap | — | None | 2025-10-01 |
`

describe('build-board', () => {
  it('liest nur die Feature-Tabelle', () => {
    const ids = parseIndex(INDEX).map((f: { id: string }) => f.id)
    expect(ids).not.toContain('PROJ-9')
    expect(ids).toHaveLength(8)
  })

  it('kürzt den Namen bis zur ersten Klammer bzw. zum Gedankenstrich', () => {
    expect(shortName('Login (Passwort und Magic Link) — live seit 14.08.')).toBe('Login')
    expect(shortName('Grundgerüst — live seit 01.06.')).toBe('Grundgerüst')
    expect(shortName('x'.repeat(100))).toHaveLength(70)
  })

  it('erkennt Einträge, die auf etwas warten', () => {
    expect(waitHint('Import (Vor `/write-spec` Antworten abwarten)')).toMatch(/^Vor/)
    expect(waitHint('Ganz normal')).toBeNull()
  })

  it('ordnet Spalten nach Status und Roadmap nach Priorität, Wartende ans Ende', () => {
    const { groups, deployed } = groupFeatures(parseIndex(INDEX))
    expect(groups.approved.map((f: { id: string }) => f.id)).toEqual(['PROJ-3'])
    expect(groups.architected.map((f: { id: string }) => f.id)).toEqual(['PROJ-4'])
    expect(groups.roadmap.map((f: { id: string }) => f.id)).toEqual(['PROJ-6', 'PROJ-5', 'PROJ-7'])
    expect(deployed.map((f: { id: string }) => f.id)).toEqual(['PROJ-2', 'PROJ-1'])
  })

  it('zeigt Obsoletes nicht und trennt wartende Einträge ab', () => {
    const board = renderBoard(parseIndex(INDEX), new Date('2025-11-10'))
    expect(board).not.toContain('PROJ-8')
    expect(board).toContain('Bereit zum Deploy: **1**')
    expect(board).toMatch(/### Wartet noch auf etwas \(1\)[\s\S]*PROJ-7/)
  })
})
