# SQL-Migrationen

Jede Datei hier wird nach dem Merge auf `master` und grüner CI **automatisch
einmal** in die Produktionsdatenbank auf dem VPS eingespielt (Workflow „Deploy
SQL Migrations“, Einrichtung: `deploy/vps/migrations/README.md`). Die Dateien in
`supabase/sql/` sind die Geschichte von vorher und werden nie automatisch
ausgeführt.

## Regeln

- Dateiname `JJJJMMTTHHMM_kurzer_name.sql` (UTC, nur `a-z`, `0-9`, `_`), z. B.
  `202612241030_notification_tenant_settings.sql`. Eingespielt wird nach Namen
  sortiert.
- Jede Datei läuft in **einer** Transaktion. Deshalb kein `begin`/`commit`
  (auch kein `end;` außerhalb von Funktionen), kein `create index
  concurrently` und kein `vacuum` in der Datei. Die CI prüft `begin`,
  `commit` und `concurrently`.
- Sie läuft als Rolle `postgres` (wie der SQL-Editor), neue Objekte gehören
  also `postgres`. Braucht eine Datei Superuser-Rechte (Extensions, `auth`,
  `cron`), steht in ihrer **ersten Zeile** `-- run-as: supabase_admin`.
- **Mehrfach ausführbar** schreiben (`if not exists`, `create or replace`,
  `drop … if exists`). Die E2E-Tests spielen jede Migration zweimal auf ihre
  lokale Datenbank.
- **Rückwärtskompatibel:** Die App-Version davor muss mit der neuen Datenbank
  weiterlaufen (Spalten hinzufügen, nichts umbenennen oder löschen), auch die
  alten Ionic-Apps 4.19.x. Migration und Web-Release starten beide nach der
  CI und warten nicht aufeinander; die Migration ist meist nach Sekunden
  fertig, der Release nach Minuten. Schlägt eine Migration fehl, geht der
  Release trotzdem raus: App-Code, der eine neue Spalte braucht, deshalb erst
  in einem PR **nach** der Migration mergen.
- E2E prüft Migrationen nur in Pull Requests. Also immer über einen PR, nie
  direkt auf `master`.
- Eine eingespielte Datei wird nie geändert. Korrekturen kommen als neue
  Datei. (Eine geänderte Datei wird nicht erneut ausgeführt, nur gemeldet.)
- Rückweg als eigene Datei `…_rollback.sql` daneben **nur in `supabase/sql/`**
  ablegen, sonst würde sie automatisch laufen.
- Rechte, RLS und `tenantId` wie überall: neue Tabellen bekommen RLS und
  Policies in derselben Migration.
