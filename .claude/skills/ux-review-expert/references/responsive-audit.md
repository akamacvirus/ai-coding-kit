# Modul: Responsive Audit (Phone, Tablet, Laptop, Desktop)

Dieses Modul lädst du, sobald ein Review mehr als ein Endgerät betrifft, die Menüstruktur auf den Prüfstand soll oder der Nutzer nach Mobile-, Tablet- oder Responsive-Tauglichkeit fragt. Es ergänzt die fünf Schwerpunkte aus SKILL.md um eine feste Prüfmethode, damit Audits wiederholbar und vergleichbar bleiben.

> Die projektspezifischen Angaben stehen gesammelt im nächsten Abschnitt und werden beim Einrichten des Projekts angepasst; der Rest ist die allgemeine Methode.

## Projekt-Stand (vor jedem Audit gegen den Code gegenprüfen und hier aktuell halten)

- **Umbruchpunkte der App** (`docs/design-system.md`, Abschnitt „Responsive"): Beispiel für ein Tailwind-Projekt: Handy unter 768 px, Tablet 768 bis 1024 px, Rechner ab 1024 px, großer Bildschirm ab 1400 px. Die Umschaltung hängt typischerweise an `md` (768 px): darunter eine Handy-Leiste unten, ab 768 px die Seitenleiste (z. B. per `useIsMobile()` aus shadcn/ui, `src/hooks/use-mobile.tsx`).
- **Bekannte Prüfstelle Tablet:** Ab 768 px bekommt jedes iPad das Rechner-Layout mit Seitenleiste, aber Finger statt Maus. Hover-Funktionen, kleine Tippziele und Tooltips (erscheinen per Finger nicht) sind dort Pflichtprüfung, hochkant (768 bis 834 px) und quer (1024 bis 1180 px).
- **Overlays:** Gibt es in `docs/design-system.md` eine Overlay-Regel (z. B. unter 768 px Blatt von unten mit fester Fußzeile, darüber zentrierter Dialog), sind Abweichungen davon ein Befund.
- **Etablierte Muster:** z. B. Handy-Leiste unten, Karten statt Tabellen auf dem Handy, Mindestgröße der Tippziele. Neue Befunde richten sich daran aus, statt ein zweites Muster einzuführen.
- **Nutzergruppen und Geräte:** je Rolle aus `docs/PRD.md` festhalten, wo und womit sie arbeitet (z. B. Profis unterwegs am Handy und am Arbeitsplatz am Laptop, oft unter Zeitdruck; Endkunden fast immer am Handy, technisch oft wenig versiert). Rollen mit eigener Navigation werden getrennt geprüft; ein reiner Admin-Bereich ist meist Rechner-only und nur auf Nachfrage Teil eines Audits.
- **Keine Nutzungsdaten:** Es ist kein Analyse-Werkzeug eingebunden (siehe SKILL.md, Methodik). Die Geräteverteilung wird nicht geschätzt; die Matrix wird nach den Nutzergruppen oben gewichtet, und das Review sagt das in einem Satz.

## Inhalt
1. Kontext klären
2. Viewport-Matrix
3. Durchführung (Browser, Screenshots, Code)
4. Prüfkatalog
5. Navigationsmuster: Entscheidungshilfe
6. Menüstruktur-Analyse
7. Bewertung und Output

---

## 1. Kontext klären

Vor dem ersten Screenshot beantworten (aus Projektwissen, Gesprächsverlauf oder per Rückfrage):

- Top-Tasks: Welche 3 bis 7 Aufgaben erledigen Nutzer am häufigsten? Diese Aufgaben sind die Testpfade.
- Nutzungssituation pro Gerät: Wo und wie wird das Gerät gehalten? Eine Hand frei oder beide? Stehend, sitzend, unterwegs, mit Handschuhen, schlechtes Netz?
- Geräteverteilung: Gibt es Analytics-Daten (Plausible, Matomo, Vercel Analytics)? Wenn ja, Matrix danach gewichten.
- Rollen: Sehen verschiedene Rollen unterschiedliche Menüs? Dann jede Rolle separat prüfen.
- Stack: Framework, CSS-Ansatz (Tailwind, CSS Modules), UI-Bibliothek (shadcn/ui, MUI). Das bestimmt, wie Lösungen formuliert werden.

## 2. Viewport-Matrix

Pflicht-Viewports (CSS-Pixel, Breite × Höhe):

| Klasse | Gerät (Beispiel) | Hochkant | Quer |
|---|---|---|---|
| Phone S | iPhone SE | 375 × 667 | 667 × 375 |
| Phone M | Android Standard | 360 × 800 | 800 × 360 |
| Phone L | iPhone 15/16 | 393 × 852 | 852 × 393 |
| Phone XL | iPhone Pro Max | 430 × 932 | – |
| Tablet S | iPad Mini | 744 × 1133 | 1133 × 744 |
| Tablet M | iPad Air / iPad 10. Gen | 820 × 1180 | 1180 × 820 |
| Tablet L | iPad Pro 13" | 1024 × 1366 | 1366 × 1024 |
| Tablet Android | Galaxy Tab | 800 × 1280 | 1280 × 800 |
| Laptop | 13" | 1280 × 800 | – |
| Laptop | 14" / 15" | 1440 × 900 | – |
| Desktop | Full HD | 1920 × 1080 | – |
| Desktop | QHD | 2560 × 1440 | – |

Zusatzfälle, die oft vergessen werden:
- iPad Split View / Slide Over: Breiten von etwa 320 bis 700 px bei voller Tablet-Höhe. Die App läuft dann in Phone-Breite auf einem Tablet.
- Phone quer mit eingeblendeter Tastatur: Es bleiben oft unter 200 px Höhe. Fixe Header und Footer fressen dann den ganzen Inhalt.
- Browser-Zoom 200 % am Laptop (WCAG 1.4.4) und Reflow bei 320 px Breite (WCAG 1.4.10).
- iPadOS Safari meldet sich standardmäßig als Desktop (User-Agent "Macintosh"). Wer Mobile-Layouts per User-Agent statt per Media Query ausliefert, zeigt iPads das Desktop-Layout mit Hover-Menüs.

Die Frameworks definieren Breakpoints unterschiedlich. Vorher die tatsächlichen Breakpoints der App ermitteln (Tailwind Default: sm 640, md 768, lg 1024, xl 1280, 2xl 1536) und prüfen, ob Tablets in eine sinnvolle Klasse fallen. Klassisches Problem: iPad quer mit 1180 px landet im Desktop-Layout, hat aber Touch statt Maus.

## 3. Durchführung

Reihenfolge nach Verfügbarkeit:

0. Im Projekt am verlässlichsten: **Playwright** gegen den lokalen Server (`npm run dev`, Adresse `http://localhost:3000`, nicht `127.0.0.1`, sonst lädt die Seite nicht fertig). Viewports frei setzbar, auch unter 500 px; die Testsuite kennt schon `Desktop Chrome` und `iPhone 13` (`playwright.config.ts`). Testkonto aus `.env.test.local` über die vorhandenen Test-Helfer, nie die Datei selbst auslesen. Geprüfte Breiten gehören als Bildschirmfotos oder als E2E-Test zur Review-Datei.
1. Live im Browser (Claude in Chrome, falls verbunden): App öffnen, Fenster per resize_window auf die Viewports setzen, pro Viewport und Top-Task Screenshots machen. Achtung: Desktop-Browserfenster haben oft eine Mindestbreite von etwa 500 px. Für Phone-Breiten dann Screenshots vom Nutzer anfordern oder den Code prüfen. Nie Formulare absenden oder Daten ändern, ohne zu fragen. Testaccount verwenden.
2. Screenshots vom Nutzer: Pro Viewport-Klasse mindestens Startseite/Dashboard, geöffnetes Menü, ein Formular, eine Liste oder Tabelle, eine Detailansicht. Echte Geräte bevorzugen, Chrome DevTools Device Mode als Ersatz.
3. Code-Analyse: Layout-Komponente, Navigationskomponente(n), globale CSS, Tailwind-Konfiguration. Suchen nach:
   - Media Queries und responsiven Prefixen (sm:, md:, lg:)
   - `:hover`-Interaktionen ohne Touch-Alternative, fehlendes `@media (hover: hover)`
   - `100vh` statt `100dvh`/`100svh` (Adressleisten-Problem auf iOS und Android)
   - fehlendes `env(safe-area-inset-*)` bei fixierten Leisten
   - `font-size` unter 16 px in Inputs (iOS zoomt beim Fokus)
   - feste Breiten in px bei Tabellen, Dialogen, Sidebars
   - `user-scalable=no` oder `maximum-scale=1` im Viewport-Meta (Zoom-Sperre, WCAG-Verstoß)

Klicks bzw. Taps pro Top-Task pro Viewport zählen. Das ist die wichtigste Vergleichszahl zwischen den Geräten.

## 4. Prüfkatalog

Jeden Punkt pro Viewport-Klasse mit OK / Problem / nicht anwendbar markieren.

### Layout
- Kein horizontales Scrollen der Seite (außer bewusst in Tabellen/Karussells)
- Inhalt nutzt die Breite sinnvoll: Auf 2560 px keine 2000 px langen Textzeilen (Zeilenlänge 45 bis 90 Zeichen), auf Tablets keine Phone-Spalte mit leeren Rändern
- Fixe Elemente (Header, Bottom-Bar, Chat-Widgets, Cookie-Banner) verdecken zusammen weniger als etwa 25 % der Höhe
- Dialoge und Modals: auf Phones als Vollbild oder Bottom Sheet, Schließen-Button erreichbar, Inhalt scrollbar
- Safe Areas (Notch, Home-Indicator) berücksichtigt

### Touch und Eingabe
- Touch-Ziele: mindestens 44 × 44 pt (Apple HIG) bzw. 48 × 48 dp (Material Design). WCAG 2.2 SC 2.5.8 verlangt als Untergrenze 24 × 24 CSS-px inklusive Abstand
- Mindestens 8 px Abstand zwischen benachbarten Zielen
- Keine Funktion nur per Hover, Rechtsklick, Doppelklick oder Drag erreichbar (WCAG 2.5.7 für Drag)
- Primäre Aktionen im Daumenbereich (untere Bildschirmhälfte) auf Phones
- Richtige Tastaturtypen: `inputmode`/`type` für E-Mail, Telefon, Zahl, Datum; `autocomplete`-Attribute gesetzt
- Tablet mit Hardware-Tastatur: Tab-Reihenfolge, Fokus sichtbar, Shortcuts funktionieren

### Navigation
- Aktueller Ort immer erkennbar (aktiver Menüpunkt, Seitentitel, ggf. Breadcrumb ab Tablet)
- Hauptziele ohne Öffnen eines Menüs sichtbar, wo der Platz es zulässt
- Zurück-Navigation funktioniert mit Browser-Zurück und Wischgeste (kein kaputter History-Stack bei Modals und Tabs)
- Menü schließt nach Auswahl, Fokus landet sinnvoll
- Tiefe: Top-Task in höchstens 3 Taps erreichbar

### Formulare
- Einspaltig auf Phones, Labels über den Feldern
- Fehlermeldungen direkt am Feld, beim Scrollen nicht außer Sicht
- Speichern-Button erreichbar, während die Tastatur offen ist
- Lange Formulare: Zwischenstand gesichert, Abschnitte oder Schritte
- Datums- und Uhrzeitauswahl touch-tauglich

### Tabellen und Listen
- Phones: Umbau zu Karten oder Listen mit den 2 bis 3 wichtigsten Spalten, Details per Tap
- Tablets: Priorisierte Spalten, horizontales Scrollen nur im Tabellencontainer, erste Spalte fixiert
- Suche und Filter erreichbar, Filterzustand sichtbar
- Swipe-Aktionen immer mit sichtbarer Alternative

### Tablet-spezifisch
- Hochkant und quer getestet, Zustand bleibt beim Drehen erhalten (Formulareingaben, Scrollposition, geöffnete Dialoge)
- Keine Ausrichtungssperre (WCAG 1.3.4)
- Master-Detail-Layouts ab etwa 900 px Breite nutzen (Liste links, Detail rechts), statt Phone-Navigation hochzuskalieren
- Split View funktioniert

### Laptop/Desktop-spezifisch
- Hover-Zustände vorhanden, aber nicht nötig
- Tastaturbedienung komplett, Skip-Link vorhanden
- Mehrspaltige Layouts nutzen Breite ab 1440 px, Inhalt auf etwa 1200 bis 1400 px begrenzt oder bewusst fluid
- Sidebar einklappbar, Zustand wird gemerkt

### Performance auf Mobilgeräten
- LCP unter 2,5 s, INP unter 200 ms, CLS unter 0,1 (Core Web Vitals, Google)
- Mit Netzwerk-Drosselung "Fast 4G" in DevTools testen
- Offline- oder Schwachnetz-Verhalten: verständliche Meldung statt leerer Seite

## 5. Navigationsmuster: Entscheidungshilfe

Grundlage: Material Design 3 "Window size classes" und Apple Human Interface Guidelines. Material 3 teilt in Compact (unter 600 dp), Medium (600 bis 839 dp), Expanded (840 bis 1199 dp), Large (1200 bis 1599 dp) und Extra-large (ab 1600 dp).

| Breite | Empfohlenes Hauptmuster | Hinweise |
|---|---|---|
| Unter 600 px (Phone) | Bottom Navigation Bar, 3 bis 5 Ziele | Weitere Ziele unter "Mehr" oder im Profil. Top-Tasks nie im Hamburger verstecken |
| 600 bis 839 px (Tablet hochkant, Split View) | Navigation Rail (schmale Icon-Leiste links mit Labels) | Bottom Bar geht auch, wirkt auf Tablets aber gestreckt |
| 840 bis 1199 px (Tablet quer, kleine Laptops) | Navigation Rail oder einklappbare Sidebar | Touch-Ziele trotzdem 44 px, weil hier Tablets landen |
| Ab 1200 px (Laptop, Desktop) | Permanente Sidebar mit Gruppen und Labels | Einklappbar auf Rail-Breite |

Regeln:
- Hamburger-Menüs senken die Auffindbarkeit. Die Nielsen Norman Group (Pernice & Budiu, "Hamburger Menus and Hidden Navigation Hurt UX Metrics", 2016) zeigte, dass versteckte Navigation auf Desktop und Mobile seltener genutzt wird als sichtbare und Aufgaben länger dauern. Hamburger nur für sekundäre Ziele.
- Mehr als 5 gleichrangige Hauptziele sind ein Signal für eine zu flache oder falsch gruppierte Struktur, nicht für ein größeres Menü.
- Globale Aktionen (z. B. "Neuer Eintrag", "Neues Projekt") als eigener Button (FAB auf Phones, Button im Header ab Tablet) statt als Menüpunkt.
- Einstellungen, Profil, Abrechnung, Hilfe sind sekundär und gehören nicht in die Bottom Bar.
- Dieselbe Struktur über alle Breakpoints: Das Muster wechselt, die Reihenfolge und Benennung der Ziele bleiben gleich.

## 6. Menüstruktur-Analyse

Wenn der Nutzer die Menüstruktur grundsätzlich hinterfragt:

1. Inventar: Alle Menüpunkte aller Ebenen und Rollen auflisten, mit Ziel-URL und Tiefe.
2. Klassifizieren: Jeder Punkt ist Top-Task (täglich), regelmäßig (wöchentlich), selten (Setup, Einstellungen) oder Admin.
3. Nutzungsdaten: Falls vorhanden, Aufrufe pro Punkt ergänzen. Sonst Nutzer schätzen lassen.
4. Probleme markieren: Dopplungen, unklare Labels (Fachjargon vs. Nutzersprache), falsch gruppierte Punkte, Top-Tasks auf Ebene 2 oder tiefer, Punkte, die eigentlich Aktionen sind.
5. Neustruktur vorschlagen: 3 bis 5 Hauptziele für die Phone-Bottom-Bar ableiten, Rest gruppieren. Als Baum darstellen, alt und neu nebeneinander.
6. Validierung vorschlagen: Tree Test (z. B. mit Optimal Workshop Treejack oder einfach als Klickdummy) mit 5 bis 10 echten Nutzern und den Top-Tasks als Aufgaben.

## 7. Bewertung und Output

Schweregrad pro Befund:
- High: Top-Task auf einem Zielgerät nicht oder nur mit Workaround erledigbar, Daten gehen verloren, WCAG-AA-Verstoß
- Medium: Top-Task erledigbar, aber deutlich langsamer oder fehleranfällig als auf anderen Geräten
- Low: Kosmetik, Inkonsistenz, Optimierung

Ergänzungen zur Review-Datei aus SKILL.md (Dateiname `docs/ux-reviews/UX-Review_Responsive-[Bereich]_[YYYY-MM-DD].md`; betrifft das Audit nur ein Feature, reicht der übliche Dateiname aus SKILL.md mit diesen Zusatzabschnitten). Die Schweregrade High, Medium und Low entsprechen den Prioritäten der Roadmap-Tabelle in SKILL.md, und jeder Befund bekommt dort eine Zeile mit `⬜ Offen`. **Die Übersicht `docs/ux-reviews/INDEX.md` (Teil A und B) wird genauso gepflegt wie bei jedem anderen Review.**

```markdown
## Geprüfte Viewports und Methode
[Tabelle: Viewport | Gerät/Emulation | Methode (live/Screenshot/Code) | Rolle]

## Geräte-Matrix
| Befund | Phone | Tablet hochkant | Tablet quer | Laptop | Desktop | Priorität |
|---|---|---|---|---|---|---|
| ... | ❌ | ⚠️ | ✅ | ✅ | ✅ | High |

## Top-Tasks: Taps/Klicks pro Gerät
| Task | Phone | Tablet | Desktop | Ziel |
|---|---|---|---|---|

## Navigation: Ist und Soll
[Menübaum alt | Menübaum neu | Muster pro Breakpoint]
```

Lösungen immer mit konkreter Umsetzung im Stack liefern (Tailwind-Klassen mit den Umbruchpunkten der App, shadcn/ui-Bausteine aus `src/components/ui/`, vorhandene Hooks), und angeben, welcher Viewport die Änderung verifiziert. Im Chat gilt weiter die Kurzfassung aus SKILL.md: keine Viewport-Tabellen, sondern Ergebnis und die wichtigsten ein bis zwei Probleme in einfacher Sprache.
