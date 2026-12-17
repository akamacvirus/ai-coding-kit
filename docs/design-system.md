# Design System

> Quelle der Wahrheit für Farben, Schrift, Abstände und Komponentenregeln. Wird von `/init` angelegt bzw. ergänzt und von `/frontend` und `/ux-review-expert` gelesen.

## Farben

| Token | Light | Dark | Verwendung |
|-------|-------|------|------------|
| `--primary` | _HSL_ | _HSL_ | Hauptaktionen, Links |
| `--secondary` | _HSL_ | _HSL_ | Nebenaktionen |
| `--accent` | _HSL_ | _HSL_ | Hervorhebungen |
| `--destructive` | _HSL_ | _HSL_ | Löschen, Fehler |

Farben immer über Tokens (`bg-primary`, `text-muted-foreground`), nie über Tailwind-Standardfarben wie `bg-blue-500`.

## Schrift

- Überschriften: _Schriftart, Gewichte_
- Fließtext: _Schriftart, Größe_

## Abstände und Radien

_Spacing-Skala, Border-Radius, Schatten._

## Komponentenregeln

- shadcn/ui zuerst, keine Eigenbauten installierter Komponenten
- Touch-Ziele mindestens 44 × 44 px
- Formulare: Label über dem Feld, Fehlermeldung unter dem Feld
