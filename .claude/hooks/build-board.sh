#!/usr/bin/env bash
# Hält features/BOARD.md aktuell (Kurzübersicht aus features/INDEX.md).
# PostToolUse: nur wenn INDEX.md bearbeitet wurde. SessionStart: immer, weil
# ein Zweigwechsel oder Merge die INDEX.md ohne Edit-Werkzeug ändert.
# Ein Fehler hier darf nie die Arbeit blockieren, deshalb immer exit 0.
INPUT=$(cat)
EVENT=$(printf '%s' "$INPUT" | jq -r '.hook_event_name // empty' 2>/dev/null)
if [ "$EVENT" != "SessionStart" ]; then
  FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
  case "$FILE" in
    */features/INDEX.md) ;;
    *) exit 0 ;;
  esac
fi
cd "$CLAUDE_PROJECT_DIR" 2>/dev/null || exit 0
[ -f scripts/build-board.mjs ] || exit 0
node scripts/build-board.mjs >/dev/null 2>&1
exit 0
