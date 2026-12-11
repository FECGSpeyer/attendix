# Release starten

Ein Merge auf `master` veröffentlicht nichts. Die CI testet jeden Stand und
baut die Web-App nur zur Prüfung (Job *Build web (ohne Veröffentlichung)*). Die
Changelog-Fragmente aus `changelog/unreleased/` sammeln sich bis zum nächsten
Release.

**Ausnahme TestFlight:** Xcode Cloud startet bei jeder Änderung an
`pubspec.yaml` auf `master` ([xcode-cloud.md](xcode-cloud.md)). Ein Merge, der
`pubspec.yaml` selbst ändert (z. B. neue oder aktualisierte Pakete, Assets),
baut deshalb weiterhin sofort eine TestFlight-Version. Sie trägt dieselbe
Version wie der letzte Release; die Build-Nummer vergibt Xcode Cloud
(`CI_BUILD_NUMBER`, sobald sie über `pubspec`-Build + 100 liegt). Web und
Version bleiben davon unberührt.

Veröffentlicht wird auf zwei Wegen:

- **Feste Releases um 12:00 und 17:00 Uhr** (deutsche Zeit, Europe/Berlin, auch
  über Sommer- und Winterzeit hinweg), nur wenn seit dem letzten Release
  mindestens ein Fragment in `changelog/unreleased/` liegt und die CI auf
  `master` grün ist. Sonst endet der geplante Lauf ohne Fehler und ohne Release
  (also auch ohne TestFlight-Build).
- **Auf Anforderung:** Will der Owner zwischendurch einen Build, schlägt der
  Release-Bot Inhalt vor (die gesammelten Fragmente und die Commits seit dem
  letzten `Version …`-Commit) und startet nach Zustimmung den Release von Hand.

Beide Wege veröffentlichen gleich: Version, Web (Cloudflare Pages und eigener
Server) und über den Versions-Commit TestFlight.

## Feste Releases (12 und 17 Uhr)

GitHub startet geplante Läufe oft deutlich zu spät, manchmal um Stunden. Der
Workflow läuft deshalb jede halbe Stunde (Minute 7 und 37, in UTC), und der
erste Job *Release planen* (`tool/release/plan_release.sh`) holt den
fälligen **Slot** nach:

- Fällig ist der letzte Slot (12:00 oder 17:00 Berliner Zeit), der höchstens
  **5 Stunden** zurückliegt: 12:00 wird bis 16:59 nachgeholt, 17:00 bis 21:59.
  Ist ein Slot älter, wartet der Release auf den nächsten Slot (keine Releases
  in der Nacht).
- Es wird nur veröffentlicht, wenn **seit dem Slot noch kein Release** war
  (kein `Version x.y.z`-Commit des Workflows auf `master` ab der Slot-Zeit).
  So gibt es nie zwei Releases pro Slot, egal wie viele Läufe ankommen. Auch
  ein Release von Hand nach 12:00 erfüllt den 12-Uhr-Slot.
- **Zum Slot-Zeitpunkt** muss schon mindestens ein unveröffentlichtes
  Fragment auf `master` gelegen haben (maßgeblich ist der letzte
  `master`-Commit vor dem Slot). Wird nach einem leeren Slot etwas gemergt,
  geht es erst mit dem nächsten Slot raus (oder per Release von Hand), nicht
  sofort beim nächsten halbstündlichen Lauf.
- Veröffentlicht wird dann der `master`-Stand zum Zeitpunkt des Laufs (also
  auch, was seit dem Slot dazukam), sofern die CI dafür grün ist (siehe
  unten).

Alle Läufe ohne Release enden grün; der Grund steht in der Zusammenfassung des
Laufs („Kein Release: …“).

**Was in Wartefällen passiert:**

- **Merge kurz vor dem Slot:** Läuft die CI des neuen Commits noch, endet der
  geplante Lauf grün ohne Release; ein späterer Lauf (bis 5 Stunden nach dem
  Slot) holt den Release nach, sobald die CI grün ist.
- **CI rot oder fehlt:** Der geplante Lauf bricht mit einer Meldung ab (Auswege
  unten). Damit nicht jede halbe Stunde ein roter Lauf entsteht, meldet er das
  nur einmal pro Slot und Commit; spätere Läufe des Slots enden grün ohne
  Release. Wird die CI danach grün (neuer Commit, „Re-run failed jobs“ oder
  CI von Hand), holt ein späterer Lauf den Slot nach.
- **Release von Hand wartet oder läuft:** Der geplante Lauf setzt aus. Ein
  normaler Release von Hand nimmt die Fragmente mit; bei `skip_version` holt
  ein späterer geplanter Lauf den Slot nach. Probeläufe (`dry_run`) halten
  geplante Releases nicht auf.
- **Ein geplanter Release läuft, während ein Release von Hand startet:** Der
  Release von Hand wartet (alle 30 Sekunden geprüft, höchstens 40 Minuten).
  Hat der geplante Release inzwischen veröffentlicht und kamen nur dessen
  Versions-Commits dazu, nimmt der Release von Hand den neuen Stand: Mit
  `skip_version` rollt er ihn aus, sonst endet er grün („schon alles
  veröffentlicht“). Kamen andere neue Commits dazu, bricht er ab und muss für
  den neuen Stand neu gestartet werden.
- **GitHub-API antwortet nicht:** Der geplante Lauf veröffentlicht nicht und
  endet grün (ein späterer holt nach); ein Release von Hand wartet weiter und
  bricht nach 40 Minuten ab bzw. stoppt in der CI-Prüfung.

**Pausieren:** Repository-Variable `SCHEDULED_RELEASES` auf `off` setzen
(*Settings → Secrets and variables → Actions → Variables*, oder
`gh variable set SCHEDULED_RELEASES --body off -R FECGSpeyer/attendix`). Zum
Fortsetzen die Variable löschen oder auf einen anderen Wert setzen. Releases
von Hand gehen weiter.

GitHub schaltet geplante Läufe ab, wenn im Repo 60 Tage lang nichts passiert;
dann den Workflow unter *Actions* wieder aktivieren.

## Release von Hand (auf Anforderung)

```bash
# Release: neue Version aus allen Fragmenten, Web veröffentlichen, TestFlight folgt
gh workflow run "Deploy to Cloudflare Pages" -R FECGSpeyer/attendix --ref master

# Probelauf: Version prüfen und bauen, nichts veröffentlichen, nichts pushen
gh workflow run "Deploy to Cloudflare Pages" -R FECGSpeyer/attendix --ref master -f dry_run=true

# Nur neu ausrollen: aktuellen master-Stand ohne neue Version veröffentlichen
gh workflow run "Deploy to Cloudflare Pages" -R FECGSpeyer/attendix --ref master -f skip_version=true
```

Den Lauf verfolgen: `gh run watch -R FECGSpeyer/attendix` (oder `gh run list -w "Deploy to Cloudflare Pages"`).
Die Läufe heißen „Release von Hand“, „Release von Hand (dry_run)“, „Release
von Hand (skip_version)“ bzw. „Fester Release (Zeitplan)“.

## Was der Release-Lauf tut

1. **CI-Prüfung** (`tool/release/ci_gate.sh`): Veröffentlicht wird genau der
   `master`-Commit, den der Lauf am Anfang festlegt (von Hand: der Commit beim
   Start; geplant: der Stand beim Start des geplanten Laufs). Später gemergte
   Commits gehören nicht dazu; ist `master` bis zum Versionsschritt
   weitergezogen, bricht der Lauf ab. Die CI für diesen Commit muss grün
   abgeschlossen sein. Es zählen nur CI-Läufe dieses Repos auf `master`, die
   durch einen Push oder von Hand gestartet wurden (keine PR-Läufe).
   - Gewertet werden nur die Prüf-Jobs der CI (Analyze, Tests, Build web),
     nicht reine Veröffentlichungs-Jobs wie *Publish Test Dashboard*. Grün
     heißt: Der CI-Lauf ist abgeschlossen, alle Prüf-Jobs sind fertig,
     mindestens einer war erfolgreich und keiner ist rot. Gibt es mehrere
     CI-Läufe für denselben Commit, entscheidet der neueste; läuft er noch,
     gilt die CI als laufend, auch wenn ein älterer Lauf grün oder rot war.
   - Commits, die nur Doku ändern (`*.md`, `docs/`), bekommen keine CI; für
     sie zählt der Commit davor.
   - Ein `Version x.y.z`-Commit des Workflows, der nur die Versionsdateien
     ändert, zählt mit dem Commit davor als geprüft, solange seine eigene CI
     noch läuft oder fehlt. Ist sie rot, stoppt der Release.

   Auswege, wenn die Prüfung stoppt:
   - **Kein CI-Lauf** für einen Commit mit Code (z. B. `[skip ci]`): CI von
     Hand starten, `gh workflow run CI -R FECGSpeyer/attendix --ref master`,
     und nach grüner CI den Release erneut starten (ein fester Release holt den
     Slot selbst nach).
   - **CI rot** nach einem vorübergehenden Fehler: im CI-Lauf „Re-run failed
     jobs“ (oder `gh run rerun --failed <id> -R FECGSpeyer/attendix`), sonst
     erst den Fehler beheben.
   - **CI läuft noch:** Release von Hand: abwarten, dann erneut starten.
     Geplant: kein Fehler, ein späterer Lauf holt nach.
2. **Version:** `tool/release/release_version.py` macht aus allen gesammelten
   Fragmenten eine Version (größter Bump), erhöht `pubspec.yaml`,
   `AppConstants.appVersion` und `assets/version_history.json` und löscht die
   Fragmente. Der Commit `Version x.y.z` geht direkt auf `master`. Ohne
   Fragmente (nur von Hand möglich) bleibt die Version gleich. Danach startet
   der Lauf die CI für den Versions-Commit (ein Push des Workflows löst selbst
   keine CI aus).
3. **Web:** Build und Veröffentlichung auf Cloudflare Pages (Production) und dem
   eigenen Server. Direkt davor prüft der Lauf, dass auf `master` keine neuere
   Version liegt; so setzt auch „Re-run failed jobs“ eines alten Laufs die
   Seite nie auf einen älteren Stand zurück.
4. **TestFlight:** Läuft automatisch mit. Xcode Cloud (`iOS TestFlight` und
   `macOS TestFlight`) startet bei einer Änderung an `pubspec.yaml` auf
   `master`, also genau beim Commit `Version x.y.z` ([xcode-cloud.md](xcode-cloud.md)).
   Mit `skip_version` oder ohne Fragmente entsteht kein solcher Commit und
   damit kein neuer TestFlight-Build.

Scheitert ein Release nach dem Versions-Commit (z. B. beim Hochladen), ist der
Slot damit trotzdem vergeben: Den fehlgeschlagenen Lauf mit „Re-run failed
jobs“ wiederholen oder einen Release von Hand mit `skip_version` starten.

**`dry_run`** baut den geprüften Stand **vor** dem Versions-Commit (der
Versions-Commit entsteht nur lokal im Lauf, die Zusammenfassung zeigt ihn).
Die gebaute App trägt also noch die alte Versionsnummer.

**Gleichzeitige Läufe:** Ein laufender Release wird nie abgebrochen. Das
Veröffentlichen selbst (Job *build-and-deploy*) läuft für Production nie
doppelt, auch nicht bei „Re-run failed jobs“ während eines anderen Release. Wird
währenddessen ein weiterer Release von Hand gestartet, wartet er; ein dritter
ersetzt den wartenden. Geplante Läufe und Probeläufe (`dry_run`) haben je eine
eigene Warteschlange und verdrängen keinen wartenden Release von Hand. Wie
geplante und manuelle Releases zusammenspielen, steht oben unter
„Feste Releases“.

Nicht Teil des Release-Laufs (weiter von Hand): Android/Play Store und
Store-Releases bzw. Patches über Shorebird ([shorebird.md](shorebird.md)),
Supabase-SQL und Edge Functions.

**Cloudflare Pages:** Veröffentlicht wird nur über diesen Workflow (Direct
Upload). Eine Git-Anbindung des Pages-Projekts (automatische Builds bei jedem
Push) muss aus sein, sonst baut Cloudflare weiter bei jedem Merge.

## Checkliste vor dem Release

- [ ] CI auf dem aktuellen `master`-Commit ist grün.
- [ ] Die nächtlichen E2E-Abläufe (Workflow `E2E`) auf `master` sind grün.
- [ ] SQL-Änderungen (`supabase/sql/`) und Edge Functions (`supabase/functions/`)
      aus dem Release-Inhalt sind vorher eingespielt und rückwärtskompatibel, also
      auch mit der heute veröffentlichten App nutzbar. Für die festen Releases
      heißt das: vor dem Merge einspielen, oder den Merge zurückhalten bzw. die
      festen Releases pausieren.
- [ ] Release von Hand: Der Owner hat dem vorgeschlagenen Zeitpunkt und Inhalt
      zugestimmt. Für die festen Releases um 12 und 17 Uhr gilt seine
      Zustimmung als erteilt; was bis dahin auf `master` gemergt ist und ein
      Fragment hat, geht raus.
