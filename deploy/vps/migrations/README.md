# SQL-Migrationen automatisch auf den VPS

Nach jedem Push auf `master`, für den die CI grün ist, startet der Workflow
`.github/workflows/deploy-migrations.yml`. Er packt `supabase/migrations/`
und schickt das Archiv per SSH an den VPS. Dort spielt
`attendix-apply-migrations` jede neue Datei ein:

- Welche Dateien schon gelaufen sind, steht in `attendix_meta.migrations`
  (Name, Prüfsumme, Zeitpunkt). Die Tabelle legt das Skript selbst an.
- Vor der ersten neuen Datei eines Laufs sichert es die Datenbank mit
  `pg_dump` nach `/opt/stack/attendix/backups/migrations/` (die neuesten 5
  bleiben).
- Jede Datei läuft mit ihrem Eintrag in einer Transaktion. Schlägt eine fehl,
  bleibt die Datenbank, wie sie war, und spätere Dateien warten. Der Workflow
  wird rot.
- „Run workflow“ (nur auf `master`) mit `check_only` zeigt nur, was neu wäre.

Der Workflow läuft erst, wenn die Repository-Variable `MIGRATIONS_DEPLOY` auf
`on` steht und die Secrets gesetzt sind.

## Einrichtung (einmalig, als root auf dem VPS)

```bash
# 1. Skript installieren (läuft als root, weil es docker braucht)
curl -fsSL https://raw.githubusercontent.com/FECGSpeyer/attendix/master/deploy/vps/migrations/attendix-apply-migrations -o /tmp/aam
install -o root -g root -m 755 /tmp/aam /usr/local/sbin/attendix-apply-migrations && rm /tmp/aam

# 2. deploy darf genau dieses Skript als root starten
echo 'deploy ALL=(root) NOPASSWD: /usr/local/sbin/attendix-apply-migrations' > /etc/sudoers.d/attendix-migrations
chmod 440 /etc/sudoers.d/attendix-migrations
visudo -c

# 3. Eigener Schlüssel, der nur dieses Skript auslösen kann
ssh-keygen -t ed25519 -N '' -C migrations-deploy-attendix -f /root/md
echo "command=\"sudo -n /usr/local/sbin/attendix-apply-migrations \\\"\$SSH_ORIGINAL_COMMAND\\\"\",restrict $(cat /root/md.pub)" \
  >> /home/deploy/.ssh/authorized_keys
cat /root/md && rm /root/md /root/md.pub   # Inhalt → GitHub-Secret VPS_MIGRATIONS_SSH_KEY
```

Das Skript nimmt den Datenbank-Container `supabase-db`, den Benutzer
`supabase_admin` und das Passwort `POSTGRES_PASSWORD` aus
`/opt/stack/attendix/supabase/.env`. Andere Namen: Umgebungsvariablen
`ATTENDIX_DB_CONTAINER`, `ATTENDIX_DB_USER`, `ATTENDIX_STACK_DIR` (z. B. in der
sudoers-Zeile mit `env_keep` oder direkt im Skript ändern).

Dann in GitHub (`FECGSpeyer/attendix` → Settings → Secrets and variables →
Actions): Secret `VPS_MIGRATIONS_SSH_KEY`, Variable `MIGRATIONS_DEPLOY=on`.
Erster Test: „Deploy SQL Migrations“ → „Run workflow“ mit `check_only`.

## Skript aktualisieren

Wie bei der Einrichtung, Schritt 1.

## Rücksicherung (Notfall)

Meist ist eine Gegen-Migration der bessere Weg. Eine Sicherung setzt **alle**
Daten zurück. Nur das betroffene Schema zurückspielen, z. B. `public`:

```bash
cd /opt/stack/attendix/supabase
export PGPASSWORD=$(sed -n 's/^POSTGRES_PASSWORD=//p' .env)
docker exec -i -e PGPASSWORD supabase-db pg_restore -h localhost -U supabase_admin -d postgres \
  -n public --clean --if-exists --single-transaction < /opt/stack/attendix/backups/migrations/vor-migration-….dump
```

Fehlermeldungen einer Migration stehen vollständig in
`/opt/stack/attendix/backups/migrations/<datei>.log`; im (öffentlichen)
Workflow-Log steht nur die erste Fehlerzeile.
