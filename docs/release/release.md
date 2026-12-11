# Release starten

Ein Merge auf `master` veröffentlicht nichts. Die CI testet jeden Stand und
baut die Web-App nur zur Prüfung (Job *Build web (ohne Veröffentlichung)*). Die
Changelog-Fragmente aus `changelog/unreleased/` sammeln sich bis zum nächsten
Release.

**Ausnahme TestFlight:** Xcode Cloud startet bei jeder Änderung an
`pubspec.yaml` auf `master` ([xcode-cloud.md](xcode-cloud.md)). Ein Merge, der
`pubspec.yaml` selbst ändert (z. B. neue oder aktualisierte Pakete, Assets),
baut deshalb weiterhin sofort eine TestFlight-Version, mit der alten
Build-Nummer. Web und Version bleiben davon unberührt.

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

1. **CI-Prüfung:** Veröffentlicht wird genau der `master`-Commit, auf dem der
   Lauf gestartet wurde; später gemergte Commits gehören nicht dazu. Der Lauf
   bricht ab, wenn die CI für diesen Commit nicht grün abgeschlossen ist. Es
   zählen nur CI-Läufe dieses Repos auf `master`, die durch einen Push oder von
   Hand gestartet wurden (keine PR-Läufe). Commits, die nur Doku ändern
   (`*.md`, `docs/`), bekommen keine CI; für sie zählt der Commit davor.
   Auswege, wenn die Prüfung stoppt:
   - **Kein CI-Lauf** für einen Commit mit Code (z. B. `[skip ci]` oder ein
     `Version x.y.z`-Commit, dessen CI nicht gestartet wurde): CI von Hand
     starten, `gh workflow run CI -R FECGSpeyer/attendix --ref master`, und
     nach grüner CI den Release erneut starten.
   - **CI rot** nach einem vorübergehenden Fehler: im CI-Lauf „Re-run failed
     jobs“ (oder `gh run rerun --failed <id> -R FECGSpeyer/attendix`), sonst
     erst den Fehler beheben.
   - **CI läuft noch:** abwarten, dann erneut starten.
2. **Version:** `tool/release/release_version.py` macht aus allen gesammelten
   Fragmenten eine Version (größter Bump), erhöht `pubspec.yaml`,
   `AppConstants.appVersion` und `assets/version_history.json` und löscht die
   Fragmente. Der Commit `Version x.y.z` geht direkt auf `master`. Hat sich
   `master` seit dem Start geändert, bricht der Lauf ab; dann nach grüner
   CI neu starten. Ohne Fragmente bleibt die Version gleich.
   Danach startet der Lauf die CI für den Versions-Commit von Hand (ein Push
   des Workflows löst selbst keine CI aus). So findet der nächste Release,
   auch einer mit `skip_version`, den Commit getestet vor. Ist sie noch nicht
   grün oder nicht gestartet, gilt der Ausweg aus Schritt 1.
3. **Web:** Build und Veröffentlichung auf Cloudflare Pages (Production) und dem
   eigenen Server.
4. **TestFlight:** Läuft automatisch mit. Xcode Cloud (`iOS TestFlight` und
   `macOS TestFlight`) startet bei einer Änderung an `pubspec.yaml` auf
   `master`, also genau beim Commit `Version x.y.z` ([xcode-cloud.md](xcode-cloud.md)).
   Mit `skip_version` oder ohne Fragmente entsteht kein solcher Commit und
   damit kein neuer TestFlight-Build.

**`dry_run`** baut den geprüften Stand **vor** dem Versions-Commit (der
Versions-Commit entsteht nur lokal im Lauf, die Zusammenfassung zeigt ihn).
Die gebaute App trägt also noch die alte Versionsnummer.

**Gleichzeitige Läufe:** Ein laufender Release wird nie abgebrochen. Wird
währenddessen ein weiterer Release gestartet, wartet er; ein dritter ersetzt
den wartenden. Probeläufe (`dry_run`) haben eine eigene Warteschlange und
verdrängen keinen wartenden echten Release.

Nicht Teil des Release-Laufs (weiter von Hand): Android/Play Store und
Store-Releases bzw. Patches über Shorebird ([shorebird.md](shorebird.md)),
Supabase-SQL und Edge Functions.

## Checkliste vor dem Release

- [ ] CI auf dem aktuellen `master`-Commit ist grün (nach dem letzten Release
      auch für dessen `Version x.y.z`-Commit).
- [ ] Die nächtlichen E2E-Abläufe (Workflow `E2E`) auf `master` sind grün.
- [ ] SQL-Änderungen (`supabase/sql/`) und Edge Functions (`supabase/functions/`)
      aus dem Release-Inhalt sind vorher eingespielt und rückwärtskompatibel, also
      auch mit der heute veröffentlichten App nutzbar.
- [ ] Der Owner hat dem vorgeschlagenen Zeitpunkt und Inhalt zugestimmt.
