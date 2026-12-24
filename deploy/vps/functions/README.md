# Edge Functions automatisch auf den VPS

Alle Edge Functions liegen in `supabase/functions/` dieses Repos. Nach jedem
Push auf `master`, für den die CI grün ist, startet der Workflow
`.github/workflows/deploy-functions.yml` (von Hand: Actions → „Deploy Edge
Functions“ → „Run workflow“). Er packt `supabase/functions/` und schickt das
Archiv per SSH an den VPS. Dort nimmt das Skript `attendix-deploy-functions`
es entgegen:

- kopiert jeden Function-Ordner nach `volumes/functions/<name>/` (Dateien, die
  im Repo gelöscht wurden, verschwinden auch dort),
- lässt `main/` (Router mit der `PUBLIC_FUNCTIONS`-Ausnahme) in Ruhe,
- löscht keine Function-Ordner, die nicht im Upload sind,
- startet `docker compose restart functions` nur, wenn sich etwas geändert hat,
  und prüft danach, dass der Container wieder läuft.

Der Workflow läuft erst, wenn die Repository-Variable `FUNCTIONS_DEPLOY` auf
`on` steht und die Secrets gesetzt sind. Sonst endet er grün mit einem Hinweis.

## Wem gehören die Functions?

Seit dem 24.12.2026 steht auf dem VPS `attendix`: Dieses Repo deployt alle
Functions, der Workflow im alten Repo ist abgeschaltet.

Bis zum Umstieg deployt das alte Repo `FECGSpeyer/attendance` die meisten
Functions. Welches Repo alles deployen darf, steht auf dem VPS in
`/etc/attendix-functions-owner` (`attendance` oder `attendix`; fehlt die Datei,
gilt `attendance`):

| Eigentümer | Upload von attendix (dieses Repo) | Upload von attendance (altes Repo) |
|---|---|---|
| `attendance` | nur die Flutter-eigenen Functions (`ai-assistant`, `birthday-sync`, `part-detect`, `part-suggest`, `werke-import`, `work-match`) | alles außer `main/` |
| `attendix` | alles außer `main/` | abgelehnt, nichts geändert |

Umschalten (als root): `echo attendix > /etc/attendix-functions-owner`,
danach einmal Actions → „Deploy Edge Functions“ → „Run workflow“ starten und
in der Ausgabe prüfen, welche Functions sich geändert haben (erwartet: nur
`_shared` mit den `npm:`-Importen). Vorher `tool/functions/sync_from_legacy.sh`
laufen lassen und mergen, damit nichts aus dem alten Repo fehlt.
Rückweg: `echo attendance > /etc/attendix-functions-owner`.

Bis zum Umschalten gilt: Eine neue Function, die nur hier entsteht, gehört in
`FLUTTER_ONLY` im Skript (danach Skript neu installieren), sonst überspringt
das Skript sie.

Der Workflow übergibt die Quelle `flutter`. Ältere Versionen des Skripts kennen
sie nicht und brechen ab. So kann dieses Repo nie über das alte Skript
deployen, das die Kopien der alten Functions übernommen hätte.

## Neue Function oder neues Secret

Neue Secrets für Functions kommen von Hand in die `.env` des Stacks (danach
`docker compose up -d --force-recreate functions`). Eine neue Function, die
ohne JWT erreichbar sein muss, gehört zusätzlich in `PUBLIC_FUNCTIONS` in
`volumes/functions/main/index.ts` (das gilt heute z. B. für `fecg-bridge`,
`ical-tenant`, `ical-org-plans`, `attendix-bot`, `send-document`,
`resend-webhook`).

## Skript aktualisieren (nach jeder Änderung an `attendix-deploy-functions`)

```bash
cd /opt/stack/attendix/attendix && git fetch -q origin   # Klon dieses Repos auf dem VPS
git show origin/master:deploy/vps/functions/attendix-deploy-functions > /tmp/attendix-deploy-functions
sudo install -o root -g root -m 755 /tmp/attendix-deploy-functions /usr/local/sbin/attendix-deploy-functions
rm /tmp/attendix-deploy-functions
```

Ohne Klon auf dem VPS geht es auch über
`curl -fsSL https://raw.githubusercontent.com/FECGSpeyer/attendix/master/deploy/vps/functions/attendix-deploy-functions -o /tmp/attendix-deploy-functions`.

## Einrichtung (einmalig)

Der Deploy-Schlüssel, `sudoers` und das Skript sind seit November 2026 für das
alte Repo eingerichtet (Nutzer `deploy`, Forced Command auf
`/usr/local/sbin/attendix-deploy-functions`). Für dieses Repo braucht es nur:

1. Das Skript aus diesem Repo installieren (siehe oben).
2. GitHub-Secrets in `FECGSpeyer/attendix` (Settings → Secrets and variables →
   Actions): `VPS_HOST`, `VPS_USER` (= `deploy`), `VPS_FUNCTIONS_SSH_KEY`
   (derselbe Schlüssel wie im alten Repo oder ein neuer, siehe unten),
   optional `VPS_KNOWN_HOSTS` (Ausgabe von `ssh-keyscan <VPS-IP>`).
3. Repository-Variable `FUNCTIONS_DEPLOY=on`.

Neuer Schlüssel (als root auf dem VPS):

```bash
ssh-keygen -t ed25519 -N '' -C functions-deploy-attendix -f /root/functions-deploy
echo "command=\"sudo -n /usr/local/sbin/attendix-deploy-functions \\\"\$SSH_ORIGINAL_COMMAND\\\"\",restrict $(cat /root/functions-deploy.pub)" \
  >> /home/deploy/.ssh/authorized_keys
cat /root/functions-deploy      # Inhalt → GitHub-Secret VPS_FUNCTIONS_SSH_KEY
rm /root/functions-deploy /root/functions-deploy.pub
```
