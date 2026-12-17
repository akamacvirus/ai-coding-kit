#!/usr/bin/env bash
INPUT=$(cat)

if [ "$(echo "$INPUT" | jq -r '.stop_hook_active')" = "true" ]; then
  exit 0
fi

cd "$CLAUDE_PROJECT_DIR" || exit 0
OUT=$(npx tsc --noEmit 2>&1)
if [ $? -ne 0 ]; then
  echo "$OUT" | head -40 >&2
  exit 2
fi
exit 0