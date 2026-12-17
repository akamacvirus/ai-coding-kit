#!/usr/bin/env bash
# Steuerung für /autopilot (.claude/skills/autopilot/SKILL.md)
#
#   bash scripts/autopilot.sh start PROJ-X [zweig-slug]   Startmarke, DB-Sicherung, Sperre an
#   bash scripts/autopilot.sh end                          Sperre aus (nur am Ende des Laufs)
#   bash scripts/autopilot.sh status                       Zeigt den laufenden Lauf
#   bash scripts/autopilot.sh restore-db <sicherung.dump>  Lokale DB auf den Stand der Sicherung
#
# Solange .claude/autopilot.lock existiert, lehnt .claude/hooks/autopilot-guard.sh alles ab,
# was die Live-App, die Live-DB, GitHub oder echte Konten erreicht.

set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
LOCK=".claude/autopilot.lock"
# Container der lokalen Supabase-DB: supabase_db_<project_id aus supabase/config.toml>.
# Fällt auf den Ordnernamen zurück; mit AUTOPILOT_DB_CONTAINER=<name> überschreibbar.
PROJECT_ID="$(sed -nE 's/^[[:space:]]*project_id[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' supabase/config.toml 2>/dev/null | head -1 || true)"
DB_CONTAINER="${AUTOPILOT_DB_CONTAINER:-supabase_db_${PROJECT_ID:-$(basename "$ROOT")}}"
# Migrations-Buchhaltung wird von db reset neu geschrieben und bleibt außen vor
EXCLUDE=(--exclude-table-data=auth.schema_migrations --exclude-table-data=storage.migrations)

die() { echo "Autopilot: $*" >&2; exit 1; }

db_running() { docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$DB_CONTAINER"; }

cmd_start() {
  local proj="${1:-}" slug="${2:-}"
  [[ "$proj" =~ ^PROJ-[0-9]+$ ]] || die "Aufruf: start PROJ-X [zweig-slug]"
  [ -f "$LOCK" ] && die "Es läuft schon ein Lauf: $(cat "$LOCK" | head -1)"
  [ -z "$(git status --porcelain)" ] || die "Arbeitsstand nicht sauber. Erst committen oder aufräumen."

  local n="${proj#PROJ-}" branch
  branch="$(git branch --show-current)"
  if [ "$branch" = "main" ]; then
    [ -n "$slug" ] || die "Auf main: Zweig-Slug angeben, z. B. start $proj export-funktion"
    git pull --ff-only -q
    git checkout -q -b "feat/proj-$n-$slug"
    branch="feat/proj-$n-$slug"
  else
    [[ "$branch" == *"proj-$n-"* ]] || die "Aktueller Zweig $branch gehört nicht zu $proj."
  fi

  local ts tag backup="" dir
  ts="$(date +%Y%m%d-%H%M%S)"
  tag="autopilot/$proj/start-$ts"
  git tag "$tag"

  dir=".autopilot/$proj-$ts"
  mkdir -p "$dir"
  if db_running; then
    backup="$dir/lokale-db.dump"
    docker exec "$DB_CONTAINER" pg_dump -U supabase_admin -d postgres -Fc --data-only \
      -n public -n auth -n storage "${EXCLUDE[@]}" > "$backup"
    git rev-parse HEAD > "$dir/commit-der-sicherung"
  fi

  cat > "$LOCK" <<EOF
$proj läuft seit $(date '+%d.%m.%Y %H:%M')
zweig=$branch
startmarke=$tag
db_sicherung=${backup:-keine (lokale DB lief nicht)}
EOF
  cat "$LOCK"
  echo "Sperre aktiv. Rückweg Code: git reset --hard $tag (auf $branch) oder git switch main"
}

cmd_end() {
  [ -f "$LOCK" ] || die "Kein Lauf aktiv."
  cat "$LOCK"
  rm "$LOCK"
  echo "Sperre aufgehoben."
}

cmd_status() {
  if [ -f "$LOCK" ]; then cat "$LOCK"; else echo "Kein Autopilot-Lauf aktiv."; fi
}

cmd_restore_db() {
  local backup="${1:-}"
  [ -f "$LOCK" ] && die "Während eines Laufs nicht erlaubt. Erst: bash scripts/autopilot.sh end"
  [ -f "$backup" ] || die "Aufruf: restore-db .autopilot/PROJ-X-…/lokale-db.dump"
  db_running || die "Lokale DB läuft nicht (npm run db:start)."
  local expected
  expected="$(cat "$(dirname "$backup")/commit-der-sicherung" 2>/dev/null || true)"
  if [ -n "$expected" ] && [ "$(git rev-parse HEAD)" != "$expected" ]; then
    die "Code steht nicht auf dem Stand der Sicherung ($expected). Erst git switch main bzw. git reset --hard auf die Startmarke."
  fi

  echo "1/3 Datenbank aus den Migrationen neu aufbauen …"
  npx supabase db reset 2>&1 | grep -E "^Finished|rror" || true
  echo "2/3 Testdaten aus dem Neuaufbau leeren …"
  docker exec -i "$DB_CONTAINER" psql -U supabase_admin -d postgres -v ON_ERROR_STOP=1 -q <<'SQL'
DO $$
DECLARE t text;
BEGIN
  SELECT string_agg(format('%I.%I', schemaname, tablename), ', ') INTO t
  FROM pg_tables
  WHERE schemaname IN ('public', 'auth', 'storage')
    AND (schemaname, tablename) NOT IN (('auth', 'schema_migrations'), ('storage', 'migrations'));
  IF t IS NOT NULL THEN EXECUTE 'TRUNCATE ' || t || ' CASCADE'; END IF;
END $$;
SQL
  echo "3/3 Sicherung einspielen …"
  docker exec -i "$DB_CONTAINER" pg_restore -U supabase_admin -d postgres --data-only \
    --disable-triggers --single-transaction < "$backup"
  echo "Lokale DB steht wieder auf dem Stand der Sicherung."
}

case "${1:-}" in
  start) shift; cmd_start "$@" ;;
  end) cmd_end ;;
  status) cmd_status ;;
  restore-db) shift; cmd_restore_db "$@" ;;
  *) sed -n '2,8p' "$0"; exit 1 ;;
esac
