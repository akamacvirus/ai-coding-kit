#!/bin/sh
# Weist Videos, Aufnahme-Ordner und Dateien über 5 MB ab.
#
#   sh scripts/check-grosse-dateien.sh --staged       vorgemerkte Dateien (pre-commit)
#   sh scripts/check-grosse-dateien.sh --alle         alle Dateien im Repo (CI)
#
# Erlaubt bleiben kleine Testvideos unter fixtures/ (bis 5 MB).
# Ausnahmen: scripts/grosse-dateien-erlaubt.txt, ein Pfad je Zeile.
# Hintergrund: scripts/git-hooks/pre-commit
GRENZE=$((5 * 1024 * 1024))
root=$(git rev-parse --show-toplevel) || exit 2
cd "$root" || exit 2
erlaubt="scripts/grosse-dateien-erlaubt.txt"
modus=${1:---staged}

case "$modus" in
  --staged) liste() { git -c core.quotePath=false diff --cached --name-only --diff-filter=AM; }
            groesse() { git cat-file -s ":$1" 2>/dev/null || echo 0; } ;;
  --alle)   liste() { git -c core.quotePath=false ls-files; }
            groesse() { git cat-file -s "HEAD:$1" 2>/dev/null || echo 0; } ;;
  *) echo "Aufruf: $0 --staged | --alle" >&2; exit 2 ;;
esac

tmp=$(mktemp)
liste | while IFS= read -r datei; do
  [ -n "$datei" ] || continue
  if [ -f "$erlaubt" ] && grep -qxF "$datei" "$erlaubt"; then continue; fi
  case "$datei" in
    demo-recordings/*|*/demo-recordings/*) echo "Aufnahme-Ordner: $datei" >>"$tmp"; continue ;;
  esac
  klein=$(printf '%s' "$datei" | tr '[:upper:]' '[:lower:]')
  case "$klein" in
    # Kleine Testvideos unter fixtures/ sind erlaubt, für sie gilt nur die 5-MB-Grenze.
    */fixtures/*) ;;
    *.mp4|*.mov|*.m4v|*.webm|*.mkv|*.avi) echo "Videodatei: $datei" >>"$tmp"; continue ;;
  esac
  g=$(groesse "$datei")
  if [ "$g" -gt "$GRENZE" ]; then
    echo "größer als 5 MB ($((g / 1024 / 1024)) MB): $datei" >>"$tmp"
  fi
done

if [ -s "$tmp" ]; then
  n=$(wc -l <"$tmp" | tr -d ' ')
  echo "" >&2
  echo "ABGEWIESEN: $n Datei(en) gehören nicht ins Repo." >&2
  head -15 "$tmp" | sed 's/^/  - /' >&2
  [ "$n" -gt 15 ] && echo "  … und $((n - 15)) weitere" >&2
  echo "" >&2
  echo "Aufnahmen und Videos gehören in einen Ordner außerhalb des Projekts." >&2
  [ "$modus" = "--staged" ] && echo "Zurücknehmen: git restore --staged <pfad>" >&2
  echo "Bewusste Ausnahme: Pfad in $erlaubt eintragen. Nie --no-verify." >&2
  rm -f "$tmp"
  exit 1
fi
rm -f "$tmp"
exit 0
