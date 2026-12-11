# Release starten

Ein Merge auf `master` veröffentlicht nichts. Die CI testet jeden Stand und
baut die Web-App nur zur Prüfung (Job *Build web (ohne Veröffentlichung)*). Die
Changelog-Fragmente aus `changelog/unreleased/` sammeln sich bis zum nächsten
Release.

Veröffentlicht wird gezielt: Der Release-Bot schlägt Zeitpunkt und Inhalt vor
(die gesammelten Fragmente und die Commits seit dem letzten `Version …`-Commit).
Erst wenn der Owner im Chat zustimmt, startet er den Release.

## Befehl

```bash
# Release: neue Version aus allen Fragmenten, Web veröffentlichen, TestFlight folgt
gh workflow run "Deploy to Cloudflare Pages" -R FECGSpeyer/attendix --ref master

# Probelauf: Version prüfen und bauen, nichts veröffentlichen, nichts pushen
gh workflow run "Deploy to Cloudflare Pages" -R FECGSpeyer/attendix --ref master -f dry_run=true

# Nur neu ausrollen: aktuellen master-Stand ohne neue Version veröffentlichen
gh workflow run "Deploy to Cloudflare Pages" -R FECGSpeyer/attendix --ref master -f skip_version=true
```

Den Lauf verfolgen: `gh run watch -R FECGSpeyer/attendix` (oder `gh run list -w "Deploy to Cloudflare Pages"`).

## Was der Release-Lauf tut

1. **CI-Prüfung:** Der Lauf bricht ab, wenn die CI für den aktuellen
   `master`-Commit nicht grün abgeschlossen ist. Commits, die nur Doku ändern
   (`*.md`, `docs/`), bekommen keine CI; für sie zählt der Commit davor. Hat ein
   Commit mit Code keinen CI-Lauf (z. B. wegen `[skip ci]`), die CI von Hand
   starten und danach den Release erneut:
   `gh workflow run CI -R FECGSpeyer/attendix --ref master`.
2. **Version:** `tool/release/release_version.py` macht aus allen gesammelten
   Fragmenten eine Version (größter Bump), erhöht `pubspec.yaml`,
   `AppConstants.appVersion` und `assets/version_history.json` und löscht die
   Fragmente. Der Commit `Version x.y.z` geht direkt auf `master`. Hat sich
   `master` seit der CI-Prüfung geändert, bricht der Lauf ab; dann nach grüner
   CI neu starten. Ohne Fragmente bleibt die Version gleich.
3. **Web:** Build und Veröffentlichung auf Cloudflare Pages (Production) und dem
   eigenen Server.
4. **TestFlight:** Läuft automatisch mit. Xcode Cloud (`iOS TestFlight` und
   `macOS TestFlight`) startet bei einer Änderung an `pubspec.yaml` auf
   `master`, also genau beim Commit `Version x.y.z` ([xcode-cloud.md](xcode-cloud.md)).
   Mit `skip_version` oder ohne Fragmente entsteht kein solcher Commit und
   damit kein neuer TestFlight-Build.

Nicht Teil des Release-Laufs (weiter von Hand): Android/Play Store und
Store-Releases bzw. Patches über Shorebird ([shorebird.md](shorebird.md)),
Supabase-SQL und Edge Functions.

## Checkliste vor dem Release

- [ ] CI auf dem aktuellen `master`-Commit ist grün.
- [ ] Die nächtlichen E2E-Abläufe (Workflow `E2E`) auf `master` sind grün.
- [ ] SQL-Änderungen (`supabase/sql/`) und Edge Functions (`supabase/functions/`)
      aus dem Release-Inhalt sind vorher eingespielt und rückwärtskompatibel, also
      auch mit der heute veröffentlichten App nutzbar.
- [ ] Der Owner hat dem vorgeschlagenen Zeitpunkt und Inhalt zugestimmt.
