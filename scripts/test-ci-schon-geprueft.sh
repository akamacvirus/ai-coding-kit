#!/usr/bin/env bash
# Selbsttest für scripts/ci-schon-geprueft.sh.
# Baut ein Wegwerf-Repo mit je einem Commit pro Fall und prüft die Entscheidung.
# Aufruf: bash scripts/test-ci-schon-geprueft.sh

set -u
skript="$(cd "$(dirname "$0")" && pwd)/ci-schon-geprueft.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp" || exit 1

git init -q .
git config user.email test@example.invalid
git config user.name test

commit() { # commit <pfad> <inhalt>
  mkdir -p "$(dirname "$1")"
  printf '%s\n' "$2" > "$1"
  git add -A && git commit -qm "$1" && git rev-parse HEAD
}

basis=$(commit src/app.ts "a")
doku1=$(commit docs/notiz.md "x")
doku2=$(commit features/PROJ-1.md "x")
doku3=$(commit .claude/rules/r.md "x")
doku4=$(commit README.md "x")
code=$(commit src/lib/data.ts "neu")
nach_code=$(commit docs/noch-was.md "y")
src_md=$(commit src/README.md "x")
wf=$(commit .github/workflows/ci.yml "x")
mig=$(commit supabase/migrations/1.sql "x")
tst=$(commit tests/a.spec.ts "x")

fehler=0
pruefe() { # pruefe <name> <erwartet> <head> [basen…]
  name=$1; erwartet=$2; shift 2
  ergebnis=$(bash "$skript" "$@" | sed -n 's/^skip=//p')
  if [ "$ergebnis" = "$erwartet" ]; then
    echo "ok    $name"
  else
    echo "FEHLER $name: erwartet skip=$erwartet, bekam skip=$ergebnis"
    fehler=1
  fi
}

pruefe "gleicher Stand (Merge-Commit)"       true  "$basis" "$basis"
pruefe "nur docs/ und features/"             true  "$doku2" "$basis"
pruefe "dazu .claude/ und README.md"         true  "$doku4" "$basis"
pruefe "Datei in src/ geändert"             false "$code" "$basis"
pruefe "Doku nach geprüftem Code"            true  "$nach_code" "$code"
pruefe "Doku nach UNgeprüftem Code"          false "$nach_code" "$doku4"
pruefe "Markdown unter src/ zählt als Code"  false "$src_md" "$nach_code"
pruefe "Workflow-Datei geändert"             false "$wf" "$src_md"
pruefe "Migration geändert"                  false "$mig" "$wf"
pruefe "Test geändert"                       false "$tst" "$mig"
pruefe "zweite Basis passt"                  true  "$doku3" "deadbeef" "$code" "$doku1"
pruefe "unbekannter Commit"                  false "$doku1" "0000000000000000000000000000000000000000"
pruefe "keine geprüften Commits"             false "$doku1"
pruefe "kein HEAD"                           false ""

exit $fehler
