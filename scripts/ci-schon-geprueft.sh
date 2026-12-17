#!/usr/bin/env bash
# Entscheidet, ob ein Prüflauf auf GitHub seine teuren Jobs überspringen darf
# (spart GitHub-Actions-Minuten, wenn sich seit dem letzten grünen Lauf nur Doku geändert hat).
#
# Aufruf: ci-schon-geprueft.sh <HEAD-SHA> [geprüfte SHAs …]
#   Die geprüften SHAs sind Commits, für die derselbe Workflow schon grün war.
#
# Ausgabe (stdout, eine Zeile je Wert, passend für $GITHUB_OUTPUT):
#   skip=true|false
#   basis=<SHA, gegen den verglichen wurde, oder leer>
#
# Regel: Überspringen nur, wenn sich HEAD gegenüber einem geprüften Commit
# ausschließlich in Doku-Pfaden unterscheidet (oder gar nicht). Jeder Fehler,
# jeder unbekannte Commit und jede andere Datei führt zum vollen Lauf.

set -u

head_sha="${1:-}"
shift || true

if [ -z "$head_sha" ]; then
  echo "skip=false"
  echo "basis="
  exit 0
fi

# Bewusst eng: nur, was nachweislich keinen Einfluss auf Lint, Unit-Tests oder
# Sicherheitstests hat. src/ (auch Markdown und Daten-Dateien dort), supabase/,
# tests/ und .github/ gehören ausdrücklich NICHT dazu.
ist_doku() {
  case "$1" in
    docs/*|features/*|.claude/*) return 0 ;;
    */*) return 1 ;;          # Markdown in Unterordnern (z. B. src/) zählt nicht
    *.md) return 0 ;;          # README.md, CLAUDE.md, AGENTS.md im Wurzelordner
    *) return 1 ;;
  esac
}

for basis in "$@"; do
  [ -n "$basis" ] || continue
  # Unbekannter Commit (nicht im Klon) → nicht vergleichbar, nächster.
  git cat-file -e "${basis}^{commit}" 2>/dev/null || continue
  dateien=$(git diff --name-only "$basis" "$head_sha" 2>/dev/null) || continue

  nur_doku=true
  while IFS= read -r datei; do
    [ -n "$datei" ] || continue
    if ! ist_doku "$datei"; then
      nur_doku=false
      break
    fi
  done <<< "$dateien"

  if [ "$nur_doku" = true ]; then
    echo "skip=true"
    echo "basis=$basis"
    exit 0
  fi
done

echo "skip=false"
echo "basis="
