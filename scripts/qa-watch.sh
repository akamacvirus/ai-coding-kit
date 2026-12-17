#!/usr/bin/env bash
# Aufpasser für eine QA-Etappe im /autopilot.
#
# Liest logs/qa-protokoll.txt mit und meldet auf der Standardausgabe nur das,
# was der Projektinhaber wissen muss: Befunde, rote Tests, Sperren, das Ende der
# Etappe, und Warnungen bei Stillstand oder Überzeit. Läuft im Hauptlauf als
# Monitor; jede ausgegebene Zeile wird eine Meldung im Chat.
#
# Aufruf: bash scripts/qa-watch.sh <Zeitbudget in Minuten>
# Endet, sobald eine Zeile „Etappe … fertig“ erscheint.
# Stillstand gilt ab QA_STALE_MIN Minuten ohne neue Zeile (Vorgabe 5).

set -u
DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$DIR/logs/qa-protokoll.txt"
BUDGET_MIN="${1:-20}"
STALE_MIN="${QA_STALE_MIN:-5}"

mkdir -p "$DIR/logs"
touch "$LOG"

start=$(date +%s)
last=$start
seen=$(wc -l < "$LOG" | tr -d ' ')
warned_stale=0
warned_budget=0

while true; do
  now=$(date +%s)
  total=$(wc -l < "$LOG" | tr -d ' ')
  if [ "$total" -gt "$seen" ]; then
    new=$(sed -n "$((seen + 1)),${total}p" "$LOG")
    seen=$total
    last=$now
    warned_stale=0
    # Nur Zeilen, auf die jemand reagieren würde; der Rest steht in der Datei.
    printf '%s\n' "$new" | grep -iE 'fertig|befund|rot|fehler|sperre|abgebrochen' || true
    if printf '%s\n' "$new" | grep -qiE 'Etappe .*fertig'; then
      exit 0
    fi
  fi
  if [ $warned_stale -eq 0 ] && [ $((now - last)) -ge $((STALE_MIN * 60)) ]; then
    echo "WARNUNG: seit ${STALE_MIN} Minuten keine neue Zeile im QA-Protokoll, die Etappe hängt womöglich"
    warned_stale=1
  fi
  if [ $warned_budget -eq 0 ] && [ $((now - start)) -ge $((BUDGET_MIN * 60)) ]; then
    echo "WARNUNG: Zeitbudget von ${BUDGET_MIN} Minuten überschritten"
    warned_budget=1
  fi
  sleep 15
done
