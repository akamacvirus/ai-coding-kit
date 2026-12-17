# Runbook: Policy-Abgleich Produktion gegen Migrationen (vor jedem RLS-Deploy)

> **Wann brauche ich das?** Immer bevor eine Migration ausgerollt wird, die RLS-Policies anlegt, ändert oder löscht, erkennbar an `CREATE POLICY`, `DROP POLICY` oder `ENABLE ROW LEVEL SECURITY` in der Migrationsdatei. Ebenso vor einer Migration, die bestehende Funktionen per `CREATE OR REPLACE` ersetzt.
>
> **Zielgruppe:** Betreiber mit Supabase-Dashboard-Zugriff, oder der Assistent über die Supabase CLI (nur lesend).
>
> **Dauer:** zwei Minuten.

## Warum das nötig ist

Die Migrationsdateien beschreiben, was in der Datenbank stehen **soll**. Sie beweisen nicht, was dort **steht**. Policies, die jemand einmal von Hand im Supabase-Dashboard angelegt hat, tauchen in keiner Migration auf, und niemand merkt es, weil nichts fehlschlägt.

Das ist gefährlich, weil Policies **permissiv** sind und mit ODER verknüpft werden. Eine einzige zu großzügige Regel hebt jede Verschärfung daneben auf. Und weil Migrationen Policies **über ihren Namen** löschen und neu anlegen, überlebt eine handangelegte Regel mit abweichendem Namen jede noch so sorgfältige Migration.

Typischer Fall: In der Produktion liegt eine Policy `authenticated_full_access` mit `USING (true)` auf `storage.objects`, die in keiner Migration steht. Eine neue Mandantentrennung bleibt dann still wirkungslos, weil jeder angemeldete Nutzer weiterhin über diese eine Regel durchkommt.

Dasselbe gilt für handangelegte Trigger und Funktionen. Ein Trigger aus dem Dashboard kann sogar Geheimnisse im Klartext in seiner Definition tragen (etwa ein Webhook-Schlüssel); solche Funde gehören in eine Migration überführt und das Geheimnis erneuert.

## Der Abgleich

### Schritt 1: Soll-Zustand lokal erzeugen

Die Migrationen sind die einzige verlässliche Quelle für den Soll-Zustand. Deshalb wird er frisch aufgebaut, nicht aus dem Gedächtnis oder aus einer gewachsenen lokalen Datenbank gelesen:

```bash
npm run db:reset
```

Soll der Zustand **vor** der neuen Migration verglichen werden, lokal nur bis zur Vorgängerversion aufbauen: `npx supabase db reset --version <letzte-ausgerollte-nummer>`.

Dann die Abfrage aus Schritt 2 **lokal** ausführen (der Containername folgt dem Muster `supabase_db_<project_id>` aus `supabase/config.toml`):

```bash
docker exec supabase_db_<project_id> psql -U postgres -c "
select policyname, cmd, roles::text
from pg_policies
where schemaname = 'storage' and tablename = 'objects'
order by policyname;"
```

### Schritt 2: IST-Zustand aus der Produktion holen

Im Supabase-Dashboard der Produktion unter **SQL Editor**:

```sql
select policyname, cmd, roles::text
from pg_policies
where schemaname = 'storage' and tablename = 'objects'
order by policyname;
```

Betrifft die Migration Tabellen im `public`-Schema statt Storage, dieselbe Abfrage mit `schemaname = 'public'` laufen lassen (dann ohne die `tablename`-Bedingung, oder auf die betroffenen Tabellen eingegrenzt).

Alternativen über die CLI, beide nur lesend:

- `npx supabase db query --linked --read-only "<abfrage>"` für die Abfrage oben
- `npx supabase db dump --linked -s <schema>` als Datei zum Diffen; als Voll-Diff gegen `npx supabase db dump --local -s <schema>` vergleichen. Einen Abzug mit Geheimnissen darin nach dem Vergleich sofort löschen

Für ersetzte Funktionen zusätzlich den Funktionsrumpf live gegen den lokalen Stand vergleichen (z. B. Prüfsumme über `pg_get_functiondef`). Weicht er ab, hat jemand ihn von Hand geändert, und `CREATE OR REPLACE` würde diese Änderung still zurückrollen.

### Schritt 3: Vergleichen

Beide Listen nebeneinanderlegen. Erwartet wird: **die Produktion enthält genau die Policies der lokalen Liste, abzüglich derjenigen, die die noch nicht ausgerollte Migration erst anlegt.** Ein schneller Vorabcheck ist die Anzahl der Policies je Schema auf beiden Seiten; bei Gleichstand zusätzlich den Wortlaut vergleichen.

Was jetzt zu tun ist:

| Befund | Bedeutung | Konsequenz |
|---|---|---|
| Listen stimmen überein | Kein Drift. | Deploy freigegeben. |
| Produktion hat eine Policy **zusätzlich** | Jemand hat sie von Hand angelegt. | **Stopp.** Erst klären, was sie tut und ob sie die geplante Verschärfung aushebelt. Sie gehört entweder in eine Migration überführt oder in derselben Migration mitgelöscht. |
| Produktion hat eine Policy **weniger** | Eine Migration ist nicht angekommen. | `npx supabase migration list --linked` prüfen und fehlende Migrationen nachziehen, bevor die neue läuft. |
| Neue Tabelle existiert live schon | Jemand hat sie von Hand angelegt. | **Stopp.** Ein `CREATE TABLE IF NOT EXISTS` würde die handangelegte Fassung samt ihren Policies still übernehmen. |

**Ein Zusatz-Befund ist immer ein Stopp, nie eine Randnotiz.** Gerade die gefährlichen Policies sehen harmlos aus.

### Schritt 4: Nachprüfung nach dem Deploy

Nach dem Einspielen dieselbe Abfrage live wiederholen: Migrationsstand (`migration list --linked`), Anzahl und Wortlaut der Policies, RLS auf neuen Tabellen aktiv, keine Rechte für `anon`, wo keine gewollt sind.

## Protokoll der Abgleiche

Jeder durchgeführte Abgleich wird hier festgehalten, damit sichtbar bleibt, wann zuletzt hingesehen wurde.

| Datum | Anlass | Schema | Ergebnis |
|---|---|---|---|
| JJJJ-MM-TT | PROJ-X, vor Migration `NNN` | z. B. `storage.objects` oder `public` | **Sauber** / **Drift gefunden:** was, und was damit passiert ist. Geprüft mit … |
