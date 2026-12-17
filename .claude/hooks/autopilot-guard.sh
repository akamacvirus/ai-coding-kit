#!/usr/bin/env bash
# Autopilot-Wächter (PreToolUse). Wirkt nur, solange .claude/autopilot.lock existiert.
# Sperrt alles, was die Live-App, die Live-DB, GitHub oder echte Konten erreicht, und
# alles, was lokal nicht über die Startmarke zurückzuholen wäre. Exit 2 = Aufruf abgelehnt.
# Ablauf und Gründe: .claude/skills/autopilot/SKILL.md

# ---------------------------------------------------------------------------
# PROJEKTEINSTELLUNGEN: hier an das eigene Projekt anpassen
# ---------------------------------------------------------------------------
# Hosts, die als „live“ gelten. Netzwerkzugriffe (curl, wget, psql …) auf diese
# Hosts werden gesperrt. Die Einträge sind Domain-Endungen, Punkte werden unten
# automatisch maskiert. Eigene Produktions-Domain(s) und Hosts externer Dienste
# mit echten Konten ergänzen, z. B. "meine-app.de api.zahlungsdienst.com".
LIVE_HOSTS="supabase.co supabase.com vercel.app vercel.com"
# Kommandozeilen-Werkzeuge, die gegen echte Konten arbeiten und im Autopilot
# komplett gesperrt sind (z. B. die CLI eines Zahlungs- oder Mail-Anbieters).
# Die Vercel-CLI ist unten ohnehin gesperrt.
LIVE_CLIS=""
# npm-Skript-Präfixe, die echte Schlüssel aus .env.local lesen und deshalb
# gesperrt sind, z. B. "payment: mail:" für Skripte wie „npm run payment:sync“.
LIVE_NPM_PREFIXES=""
# ---------------------------------------------------------------------------

DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
LOCK="$DIR/.claude/autopilot.lock"
[ -f "$LOCK" ] || exit 0

# Aus den Listen oben Regex-Alternativen bauen (Punkte maskieren)
to_alt() { printf '%s' "$1" | tr -s '[:space:]' '\n' | sed '/^$/d; s/\./\\./g' | paste -sd'|' -; }
LIVE_HOSTS_RE=$(to_alt "$LIVE_HOSTS")
LIVE_CLIS_RE=$(to_alt "$LIVE_CLIS")
LIVE_NPM_RE=$(to_alt "$LIVE_NPM_PREFIXES")

INPUT=$(cat)
TOOL=$(printf '%s' "$INPUT" | jq -r '.tool_name // empty')

block() {
  echo "AUTOPILOT-SPERRE: $1" >&2
  echo "Nicht umgehen und keinen Ersatzweg suchen. Anhalten, den Projektinhaber per AskUserQuestion fragen und den Vorfall im Abschlussbericht unter \"Haltepunkte\" nennen." >&2
  exit 2
}

# Befehlsposition: Anfang, nach ; & | ( $( oder Backtick, optional mit npx/exec davor
P='(^|[;&|(`]|\$\()[[:space:]]*((npx|exec|command|sudo|env)([[:space:]]+-[a-zA-Z-]+)*[[:space:]]+)?'
has() { printf '%s' "$CMD" | grep -Eq -- "$1"; }

case "$TOOL" in
  Bash)
    CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty')
    # Reiner Text, der per `cat` in eine Datei geht (Heredoc), ist kein Befehl:
    # Sein Inhalt wird nicht geprüft, sonst sperrt schon ein Befehlsname im
    # Protokolltext. Andere Heredocs (bash, python …)
    # werden weiter vollständig geprüft.
    CMD=$(printf '%s\n' "$CMD" | awk '
      skip { t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t); if (t == delim) { skip = 0; print } ; next }
      {
        print
        if (match($0, /(^|[;&|( \t])cat[ \t][^<]*<<-?[ \t]*[\x27"]?[A-Za-z_][A-Za-z0-9_]*[\x27"]?/)) {
          d = substr($0, RSTART, RLENGTH); sub(/^.*<<-?[ \t]*/, "", d); gsub(/[\x27"]/, "", d)
          delim = d; skip = 1
        }
      }')

    # Schutz des Wächters selbst, der Sperrdatei und der DB-Sicherung
    if has '(rm|mv|cp|truncate|sed[[:space:]]+-i|tee|>)[^;&|]*(autopilot\.lock|\.autopilot/|\.claude/settings|\.claude/hooks)'; then
      block "Sperrdatei, DB-Sicherung, Einstellungen und Hooks sind während des Laufs schreibgeschützt. Beenden nur mit: bash scripts/autopilot.sh end"
    fi

    # Live-Endpunkte (Liste LIVE_HOSTS oben: Supabase-Cloud, Vercel, Produktion, externe Dienste)
    if [ -n "$LIVE_HOSTS_RE" ] && has "${P}(curl|wget|http|https|psql|pg_dump|pg_restore|nc)[[:space:]][^;&|]*(${LIVE_HOSTS_RE})"; then
      block "Netzwerkzugriff auf Live-Dienste."
    fi
    if has "${P}(psql|pg_dump|pg_restore)[[:space:]]" && has 'postgres(ql)?://' && ! has 'postgres(ql)?://[^@[:space:]]*@(127\.0\.0\.1|localhost)'; then
      block "Datenbankverbindung zu einem nicht-lokalen Server."
    fi

    # Supabase-CLI: Positivliste. Vieles läuft ohne Zusatz gegen das verknüpfte Live-Projekt.
    if has "${P}supabase[[:space:]]"; then
      # Seit CLI 3 heißt die Live-Option --remote (--linked ist veraltet); beide sperren.
      if has '--linked|--remote|--project-ref|--db-url|--experimental'; then
        block "Supabase-Befehl gegen das Live-Projekt (--remote/--linked/--project-ref/--db-url)."
      fi
      SUBS=$(printf '%s' "$CMD" | grep -Eo 'supabase[[:space:]]+[a-z-]+([[:space:]]+[a-z-]+)?' | sed -E 's/^supabase[[:space:]]+//; s/[[:space:]]+/ /g')
      while IFS= read -r SUB; do
        [ -z "$SUB" ] && continue
        case "$SUB" in
          # „db query“ läuft ohne Zusatz gegen die lokale Datenbank (CLI 3); mit --remote oben gesperrt.
          start*|stop*|status*|--version*|help*|"db reset"*|"db lint"*|"db diff"*|"db query"*|"migration new"*|"migration up"*|test*) ;;
          "db dump"*|"gen types"*|"migration list"*)
            has '--local' || block "\"supabase $SUB\" läuft ohne --local gegen die Live-DB." ;;
          *) block "\"supabase $SUB\" ist im Autopilot nicht erlaubt (nur lokale Befehle: start, stop, status, db reset, db lint, db diff, db query, migration new/up, db dump --local, gen types --local)." ;;
        esac
      done <<EOF
$SUBS
EOF
    fi

    # Deploy, Konten, GitHub
    has "${P}vercel([[:space:]]|$)" && block "Vercel-Befehle (Deploy, Umgebungsvariablen) sind dem Projektinhaber vorbehalten."
    if [ -n "$LIVE_CLIS_RE" ] && has "${P}(${LIVE_CLIS_RE})([[:space:]]|$)"; then
      block "CLI gegen echte Konten (Liste LIVE_CLIS im Wächter)."
    fi
    if [ -n "$LIVE_NPM_RE" ] && has "npm[[:space:]]+run[[:space:]]+(${LIVE_NPM_RE})"; then
      block "Dieses npm-Skript liest echte Schlüssel aus .env.local (Liste LIVE_NPM_PREFIXES im Wächter)."
    fi
    if has "${P}gh[[:space:]]" && ! has "${P}gh[[:space:]]+((run|pr|issue)[[:space:]]+(view|list|watch|checks|status|diff)|auth[[:space:]]+status)"; then
      block "GitHub-Befehle mit Schreibwirkung (nur ansehen ist erlaubt)."
    fi

    # Git: nichts nach außen, nichts auf main, nichts Unwiderrufliches
    has "${P}git([[:space:]]+-C[[:space:]]+(\"[^\"]*\"|'[^']*'|[^[:space:]]+))?[^;&|]*[[:space:]](push)([[:space:]]|$)" && block "git push. Hochladen startet eine Vercel-Vorschau gegen die Live-DB und gehört dem Projektinhaber oder /deploy. (Steht \"push\" nur im Text einer Commit-Nachricht, die Nachricht umformulieren.)"
    has "${P}git[^;&|]*[[:space:]](merge|rebase|filter-branch|update-ref|clean)([[:space:]]|$)" && block "git merge/rebase/clean verändert die Historie oder löscht unversionierte Dateien."
    has "${P}git[^;&|]*[[:space:]]reset[^;&|]*--(hard|merge|keep)" && block "git reset --hard verwirft Arbeit."
    has "${P}git[^;&|]*[[:space:]]branch[^;&|]*[[:space:]](-d|-D|--delete|-f|--force|-m|-M)([[:space:]]|$)" && block "Zweige löschen oder umbenennen."
    has "${P}git[^;&|]*[[:space:]]tag[^;&|]*[[:space:]](-d|--delete|-f)([[:space:]]|$)" && block "Startmarke oder andere Tags löschen/überschreiben."
    has "${P}git[^;&|]*[[:space:]]stash[[:space:]]+(drop|clear)" && block "Stash löschen."
    has "${P}git[^;&|]*[[:space:]](checkout|switch)([[:space:]]+-[a-zA-Z]+)*[[:space:]]+(origin/)?main([[:space:]]|$)" && block "Wechsel auf main. Der Autopilot bleibt auf seinem Feature-Zweig."
    if has "${P}git[^;&|]*[[:space:]]commit([[:space:]]|$)"; then
      BR=$(git -C "$DIR" branch --show-current 2>/dev/null)
      [ "$BR" = "main" ] && block "Commit auf main."
    fi

    # Prozesse: der Dev-Server auf :3000 gehört dem Projektinhaber
    has "${P}(kill|pkill|killall|kill-port)([[:space:]]|$)|xargs[^;&|]*[[:space:]]kill([[:space:]]|$)" && block "Prozesse beenden. Eigene Hintergrundaufgaben mit TaskStop beenden, fremde nie."

    # Server direkt starten lädt .env.local mit echten Schlüsseln (Mail, Sentry …)
    has "${P}(next[[:space:]]+(dev|start)|npm[[:space:]]+(run[[:space:]]+)?(dev|start))([[:space:]]|$)" && block "Server direkt starten lädt die echten Schlüssel aus .env.local. Server nur über Playwright starten lassen (npm run test:e2e:scoped oder test:e2e:full:bg)."

    # E2E nur auf einem freien Port, sonst übernimmt Playwright den fremden Dev-Server samt
    # echten Schlüsseln. Mit E2E_PORT=<n> (etwa 3100) startet der Lauf seinen eigenen
    # Server auf diesem Port; geprüft wird dann dieser Port.
    if has "playwright[[:space:]]+test|test:e2e"; then
      E2E_P=$(printf '%s' "$CMD" | grep -oE 'E2E_PORT=[0-9]+' | head -1 | cut -d= -f2)
      E2E_P="${E2E_P:-3000}"
      if lsof -nP -iTCP:"$E2E_P" -sTCP:LISTEN >/dev/null 2>&1; then
        if [ "$E2E_P" = "3000" ]; then
          block "Port 3000 ist belegt (vermutlich der Dev-Server des Projektinhabers). Stattdessen mit E2E_PORT=3100 vor dem Befehl auf eigenem Port testen."
        else
          block "Port $E2E_P ist belegt. Einen anderen freien Port wählen oder den Projektinhaber fragen."
        fi
      fi
    fi

    # Rekursives Löschen an Stellen, die Git nicht zurückbringt
    if has "${P}rm[[:space:]]+(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)"; then
      if has '[[:space:]](/|~|\$HOME|\.\.|\.git|\.next|supabase|src|features|docs|tests|node_modules)(/|[[:space:]]|$)|[[:space:]]\.(/)?([[:space:]]|\*|$)'; then
        block "Rekursives Löschen von Projekt- oder Systemordnern."
      fi
    fi

    # Umgebungsdateien
    has '(>|tee|sed[[:space:]]+-i|mv|cp|rm)[^;&|]*\.env' && block "Umgebungsdateien (.env*) ändern."
    ;;

  Edit|Write|MultiEdit|NotebookEdit)
    FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')
    case "$FILE" in
      *autopilot.lock|*/.autopilot/*|*/.claude/settings.json|*/.claude/settings.local.json|*/.claude/hooks/*)
        block "Sperrdatei, DB-Sicherung, Einstellungen und Hooks sind während des Laufs schreibgeschützt." ;;
      */.env*|.env*) block "Umgebungsdateien (.env*) ändern." ;;
    esac
    case "$FILE" in
      "$DIR"/*|/tmp/*|/private/tmp/*|"$HOME"/.claude/projects/*|"$HOME"/.claude/plans/*) ;;
      *) block "Schreiben außerhalb des Projektordners: $FILE" ;;
    esac
    ;;

  mcp__*)
    # Externe Dienste nur lesen
    if printf '%s' "$TOOL" | grep -Eqi '(create|update|delete|send|trash|share|execute|apply|deploy|upload|publish|mutation|batch|forward|reply|label|move|spam|restore|set|cancel|stop|spawn|invoke_write|control|respond|import|switch|duplicate|resolve|analyze)'; then
      block "Schreibende Aktion bei einem externen Dienst ($TOOL)."
    fi
    ;;
esac

exit 0
