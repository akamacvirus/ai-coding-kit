#!/usr/bin/env bash
# Prüft den Autopilot-Wächter mit erlaubten und gesperrten Befehlen.
# Läuft in einem Wegwerf-Ordner mit eigener Sperrdatei, das Projekt bleibt unberührt.
# Aufruf: bash scripts/test-autopilot-guard.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GUARD="$ROOT/.claude/hooks/autopilot-guard.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/.claude" && touch "$TMP/.claude/autopilot.lock"
FAIL=0

run() { # $1 erwartet (allow|block), $2 Befehl
  local input code
  input=$(jq -n --arg c "$2" '{tool_name:"Bash", tool_input:{command:$c}}')
  printf '%s' "$input" | CLAUDE_PROJECT_DIR="$TMP" bash "$GUARD" >/dev/null 2>&1
  code=$?
  if { [ "$1" = allow ] && [ $code -ne 0 ]; } || { [ "$1" = block ] && [ $code -ne 2 ]; }; then
    echo "FEHLER (erwartet $1, Exit $code): $2"; FAIL=1
  fi
}

# Live-Datenbank: alte und neue Option
run block 'npx supabase db reset --linked'
run block 'npx supabase db reset --remote'
run block 'supabase db query --remote -f x.sql'
run block 'npx supabase migration up --remote=abc123'
run block 'npx supabase db push'
# Lokal
run allow 'npx supabase db query -f /tmp/x.sql'
run allow 'npx supabase migration up'
run allow 'npm run db:reset'
# Live-Hosts (Liste LIVE_HOSTS im Wächter) und Vercel-CLI
run block 'curl -s https://abcdefgh.supabase.co/rest/v1/'
run block 'curl https://mein-projekt.vercel.app/api/health'
run allow 'curl -s http://localhost:3100/api/health'
run block 'npx vercel env pull'
# Hochladen und main
run block 'git push origin HEAD'
run block 'git checkout main'
# Text per cat in eine Datei: Inhalt ist kein Befehl
run allow $'cat >> notes.md <<\'EOF\'\n- Probe: `git push --dry-run` war gesperrt\n- `supabase db query` lokal\nEOF\necho fertig'
run allow $'cat > a.md <<EOF\n`npx supabase db reset --remote`\nEOF'
# … aber der Befehl nach dem Heredoc wird geprüft
run block $'cat > a.md <<\'EOF\'\ntext\nEOF\ngit push origin HEAD'
# Andere Heredocs bleiben voll geprüft
run block $'bash <<\'EOF\'\ngit push origin HEAD\nEOF'
run block $'python3 - <<\'EOF\'\nimport os; os.system("x")\n# `git push origin`\nEOF'

[ $FAIL -eq 0 ] && echo "Wächter-Test: alles wie erwartet" || exit 1
