---
paths:
  - "src/app/api/**"
  - "src/app/**/route.ts"
  - "src/app/**/actions.ts"
  - "src/middleware.ts"
  - "src/lib/**"
  - "supabase/**"
---

# Backend Development Rules

## Database (Supabase)
- ALWAYS enable Row Level Security on every table
- Create RLS policies for SELECT, INSERT, UPDATE, DELETE
- Add indexes on columns used in WHERE, ORDER BY, and JOIN clauses
- Use foreign keys with ON DELETE CASCADE where appropriate
- Never skip RLS - security first
- RLS `WITH CHECK` is a row predicate, NOT a column allow-list — omitting a column does not protect it. To lock columns: `REVOKE UPDATE ON <table> FROM authenticated;` then `GRANT UPDATE (safe_col, ...)` back, in the same migration
- Any migration with a broad `GRANT ... ON ALL TABLES IN SCHEMA public` silently voids all earlier column-level locks — re-apply them in a later-numbered migration
- **Trigger-Funktionen brauchen ein eigenes REVOKE, auch gegen `service_role`:** Setzt eine Migration `ALTER DEFAULT PRIVILEGES … GRANT EXECUTE ON FUNCTIONS TO service_role`, bekommt **jede** neue Funktion in `public` automatisch service_role-EXECUTE. Für RPC-Funktionen ist das gewollt, für Trigger-Helfer nicht. Jede neue Trigger-Funktion deshalb in derselben Migration mit `REVOKE ALL ON FUNCTION public.<name>() FROM PUBLIC, anon, authenticated, service_role;` sperren. Hängt sie an `auth.users`, zusätzlich `GRANT EXECUTE … TO supabase_auth_admin`. Ein Test, der die EXECUTE-Rechte der Trigger-Helfer prüft, braucht eine Prüfliste; **neue Trigger-Funktion dort mit eintragen**, sonst bewacht sie niemand
- `CREATE OR REPLACE FUNCTION` setzt Rechte **nicht** zurück; wer eine Rechte-Abweichung sieht, sucht die Ursache also nicht dort, sondern bei den Default-Privileges
- Datenbankfunktionen: neue Funktionen sind für `anon`/`authenticated` **standardmäßig zu** (Default-Privileges per Migration revoked). Jede per RPC aufgerufene Funktion braucht in derselben Migration einen expliziten `GRANT EXECUTE … TO authenticated` (User-Client) bzw. `TO service_role` (Admin-Client); `DROP` + `CREATE` setzt Grants zurück. `REVOKE … FROM PUBLIC` allein reicht auf dem gehosteten Supabase nicht, dort vergibt die Plattform Einzelrechte an `anon`/`authenticated` automatisch (Details: `docs/production/supabase-security-advisor.md`)
- On column-restricted tables, `.select('*')` (even head-only counts) returns 403 — select a named allowed column instead: `.select('id', { count: 'exact', head: true })`
- Storage RLS: jeder Bucket hat ausdrückliche Policies je Verb, tenant-präfixierte Buckets prüfen `(storage.foldername(name))[1] = public.get_tenant_id()::text`. Pfadbasierte Checks funktionieren; eine pauschale `authenticated_full_access`-Policy ist keine Lösung
- Vor jeder Sicherheits-Migration den IST-Zustand der Zielumgebung abziehen (`npx supabase db dump --linked -s <schema>`), nicht nur `migration list` prüfen. Eine von Hand angelegte Policy mit `USING (true)`, die in keiner Migration steht, macht neue Regeln still wirkungslos, weil RLS-Policies permissiv sind und ODER-verknüpft werden
- Storage RLS: **Jede DELETE-Policy braucht eine SELECT-Policy mit mindestens derselben Reichweite.** Die Storage-API ermittelt die zu löschenden Objekte zuerst per SELECT und löscht dann die Treffer — ohne passendes SELECT ist `remove()` ein stiller No-Op: HTTP 200, leere Trefferliste, kein Fehler. Typischer Fall: DELETE für den Uploader, SELECT nur für Admins, die Mengen überschneiden sich nie
- Storage RLS: **SELECT ist bei `upsert: true` Pflicht.** Ein Upsert wird zu `INSERT ... ON CONFLICT DO UPDATE` und braucht SELECT, um die kollidierende Zeile zu sehen. Fehlt sie, meldet Postgres „new row violates row-level security policy" und zeigt damit auf die Pfadprüfung statt auf die wahre Ursache. Nie `FOR ALL` verwenden — es verdeckt diese Regel
- Storage RLS: In Policy-Unterabfragen die äußere Spalte **voll qualifizieren** (`storage.objects.name`). Hat die verknüpfte Tabelle selbst eine Spalte `name`, bindet ein unqualifiziertes `name` an die innere Tabelle und der Check ist still immer falsch
- Storage RLS immer über die laufende App verifizieren, nicht nur per SQL: der Upsert-Pfad entsteht erst in der Storage-API. Direktes `DELETE FROM storage.objects` ist per Trigger verboten („Use the Storage API instead"), Löschregeln lassen sich nur über die App prüfen
- Platform-Admins haben kein `tenant_id`; ihre Storage-Zugriffe laufen über `createAdminClient()` (service_role) und umgehen RLS. Ihnen keinen Mandanten zuordnen, um Policies zu „reparieren"

## Migrations
- SQL migrations live in `supabase/migrations/` as `NNN_name.sql`; `scripts/` is only for helper scripts (e.g. `db-full-reset.sql`)
- Generated columns cannot use `timestamptz + interval` (only STABLE, not IMMUTABLE — fails with error 42P17). Use a normal column populated by a `BEFORE INSERT OR UPDATE` trigger instead (e.g. a `set_<table>_ends_at` trigger that fills `ends_at` from `starts_at + duration`)

## API Routes
- Validate all inputs using Zod schemas before processing
- Always check authentication: verify user session exists
- Return meaningful error messages with appropriate HTTP status codes
- Use `.limit()` on all list queries

## Query Patterns
- Use Supabase joins instead of N+1 query loops
- Use `unstable_cache` from Next.js for rarely-changing data
- Always handle errors from Supabase responses

## Security
- Never hardcode secrets in source code
- Use environment variables for all credentials
- Validate and sanitize all user input
- Use parameterized queries (Supabase handles this)
