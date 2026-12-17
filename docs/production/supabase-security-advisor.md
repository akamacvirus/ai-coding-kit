# Supabase Security Advisor

Anleitung für den Umgang mit dem Security Advisor im Supabase-Dashboard (Advisors → Security Advisor): was er typischerweise meldet, welche Konvention für Datenbankfunktionen ihn still hält und wie man akzeptierte Warnungen dokumentiert.

## Was der Advisor prüft und warum Funktionen aufschlagen

Das gehostete Supabase legt für die Migrationsrolle `postgres` Default-Privileges an, die **jeder neuen Funktion automatisch `EXECUTE` für `anon`, `authenticated` und `service_role`** geben. Ein `REVOKE … FROM PUBLIC` entfernt nur das allgemeine Recht, nicht diese Einzelrechte. Lokal (Supabase CLI) existieren die Default-Privileges nicht, deshalb ist der Unterschied in keiner lokalen QA sichtbar.

Abhilfe ist eine eigene Härtungs-Migration, die den Zustand für alle bestehenden Funktionen explizit setzt und den Automatismus für künftige Funktionen aufhebt:

```sql
-- künftige Funktionen nicht mehr automatisch freigeben
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon, authenticated;

-- bestehende Funktionen: Rechte entziehen, danach gezielt wieder vergeben (siehe unten)
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon, authenticated;

-- jede Funktion mit festem search_path
ALTER FUNCTION public.meine_funktion(uuid) SET search_path = public;
```

## Konvention für neue Datenbankfunktionen

Neue Funktionen sind für `anon` und `authenticated` **standardmäßig zu**. Jede Funktion, die aus der App aufgerufen wird, braucht in derselben Migration einen expliziten Grant:

```sql
-- aus einer API-Route mit dem User-Client (Guard nutzt auth.uid()):
GRANT EXECUTE ON FUNCTION public.meine_funktion(uuid) TO authenticated;

-- nur vom Server über createAdminClient():
GRANT EXECUTE ON FUNCTION public.meine_funktion(uuid) TO service_role;
```

Wichtig: `CREATE OR REPLACE` behält Rechte, `DROP` + `CREATE` setzt sie zurück. Nach einem Neuanlegen den Grant wiederholen. Ein vergessener Grant fällt nicht im Advisor auf, sondern in der App als `42501 permission denied for function …`.

Trigger-Funktionen bekommen keinen Grant, sondern ein eigenes `REVOKE ALL … FROM PUBLIC, anon, authenticated, service_role` (Details in `.claude/rules/backend.md`).

Prüfabfrage (lokal oder im SQL-Editor), die den Grant-Zustand aller Funktionen zeigt:

```sql
select p.proname,
  has_function_privilege('anon', p.oid, 'EXECUTE')          as anon,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated,
  has_function_privilege('service_role', p.oid, 'EXECUTE')  as service_role,
  p.prosecdef                                               as security_definer,
  coalesce(array_to_string(p.proconfig, ','), '')           as config
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' order by 1;
```

Erwartung nach der Härtung: `anon` überall `f`; `authenticated` nur bei den RPCs für den User-Client und den RLS-Helfern (z. B. `get_tenant_id`); `config` überall `search_path=public`.

## Akzeptierte Warnungen dokumentieren

Nicht jede Warnung ist ein Fehler. Was bewusst so bleibt, gehört mit Grund und Rückweg in eine Tabelle in dieser Datei, damit niemand es später „repariert“. Die Zeilen unten sind typische Beispiele; im eigenen Projekt durch die echten Einträge ersetzen:

| Warnung | Status | Grund |
|---|---|---|
| `auth_leaked_password_protection` | Beispiel | Der HaveIBeenPwned-Abgleich ist nur ab dem Pro-Plan verfügbar. Im Free-Plan akzeptieren, im Pro-Plan einschalten: Dashboard → Authentication → Providers → Email → „Prevent use of leaked passwords". |
| `auth_otp_long_expiry` | Beispiel | Wer die Gültigkeit der E-Mail-Links bewusst über 3600 s anhebt (etwa weil Einladungen sonst verfallen, bevor der Empfänger sie öffnet), trägt hier Wert, Grund und Gegenrechnung ein: Der Link ist einmalig einlösbar, jeder Neuversand entwertet den alten. Der Wert gilt für alle E-Mail-Links (Einladung, Recovery, Passwort-Reset). Rückweg: Dashboard → Authentication → Emails → Wert auf 3600 stellen. |
| `authenticated_security_definer_function_executable` | Beispiel | Der Advisor meldet **jede** SECURITY-DEFINER-Funktion, die eingeloggte Nutzer aufrufen dürfen, unabhängig von internen Prüfungen. Akzeptabel nur für bewusst freigegebene RPCs mit internem Guard (z. B. Rolle `platform_admin`, eigener Mandant, eigene Datensätze) und für RLS-Helfer, die nur das eigene Profil lesen. Diese Funktionen hier namentlich mit ihrem Guard auflisten. Sie brauchen SECURITY DEFINER, um RLS für ihren kontrollierten Zweck zu umgehen; ein Wechsel auf INVOKER würde sie kaputt machen. Supabase-Linter-Doku, Option 3: „intentional public API, validates inputs". Neuer Eintrag in dieser Liste = prüfen, ob die neue Funktion einen internen Guard hat. |

Unter der Tabelle den aktuellen Stand festhalten (Anzahl der Warnungen, alle akzeptiert), damit ein Anstieg nach einem Deploy sofort auffällt.

## Drift zwischen Live-DB und Migrationen

Im Dashboard angelegte Objekte (Policies, Funktionen, Trigger, Event-Trigger aus Dashboard-Snippets) stehen in keiner Migration und existieren lokal nicht. Ein typisches Beispiel ist ein Event-Trigger `ensure_rls` an `ddl_command_end`, der über `public.rls_auto_enable()` für neue Tabellen automatisch RLS einschaltet. So etwas kann als Sicherheitsnetz bleiben, braucht dann aber eine bedingte Rechte-Entziehung in der Härtungs-Migration (`IF EXISTS`, `REVOKE … FROM PUBLIC, anon, authenticated`) und einen Eintrag in dieser Datei. Soll es weg: zuerst `drop event trigger ensure_rls;`, dann `drop function public.rls_auto_enable();`.

Der Drift-Check aus `docs/runbooks/rls-policy-drift-check.md` prüft vor allem Policies; für Funktionen die Abfrage oben mit `supabase/migrations/` abgleichen (`select evtname, evtfoid::regproc from pg_event_trigger;` zeigt zusätzlich die Event-Trigger).

## Nach jedem Push auf die Live-DB

1. Dashboard → Advisors → Security Advisor → „Refresh".
2. Erwartung: keine Funktions-Warnungen, keine `rls_policy_always_true`; übrig bleiben nur die akzeptierten Einträge aus der Tabelle oben.
3. Smoke-Test mit einem Testkonto: die wichtigsten Abläufe, die über RPCs laufen, einmal durchklicken (z. B. Datensatz anlegen, Passwort ändern).
