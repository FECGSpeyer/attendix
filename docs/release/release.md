# Release starten

**Jeder grüne Merge bzw. Push auf `master` ohne `[skip ci]` veröffentlicht.**
Sobald die CI für den Push auf `master` grün abgeschlossen ist und mindestens
ein Changelog-Fragment in `changelog/unreleased/` liegt, startet der Workflow
`Deploy to Cloudflare Pages` den Release (Lauf „Release nach Merge: …“):
Version, Web (Cloudflare Pages und eigener Server), die Windows-App als
GitHub-Release ([windows.md](../windows.md)) und über den Versions-Commit
TestFlight.

Kein Release gibt es, wenn

- der Merge kein Fragment mitbringt und keins mehr liegt (reine Doku-, Test-
  oder CI-Änderungen). Ohne Fragment wird auch nichts neu ausgerollt; dafür
  gibt es den Release von Hand mit `skip_version`,
- die CI rot ist oder abgebrochen wurde. Wird sie wiederholt („Re-run failed
  jobs“) und ist dann grün, startet der Release von selbst,
- der Push `[skip ci]` trägt (keine CI, also auch kein Release). Seine
  Fragmente gehen mit dem nächsten grünen Merge raus,
- der Push nur Doku ändert (`*.md`, `docs/`): Die CI läuft dafür nicht,
- Releases pausiert sind (`AUTO_RELEASES=off`, siehe unten).

Alle Läufe ohne Release enden grün; der Grund steht in der Zusammenfassung des
Laufs („Kein Release: …“).

Daneben gibt es den **Release von Hand**: Will der Owner einen Release ohne
neuen Merge (z. B. nach einer Pause oder zum Neu-Ausrollen), startet der
Release-Bot ihn nach Zustimmung (unten).

**Ausnahme TestFlight:** Xcode Cloud startet bei jeder Änderung an
`pubspec.yaml` auf `master` ([xcode-cloud.md](xcode-cloud.md)). Ein Merge, der
`pubspec.yaml` selbst ändert (z. B. neue oder aktualisierte Pakete, Assets),
baut deshalb zusätzlich sofort eine TestFlight-Version mit der Version des
letzten Release; die Build-Nummer vergibt Xcode Cloud (`CI_BUILD_NUMBER`,
sobald sie über `pubspec`-Build + 100 liegt).

## Release nach dem Merge

Der Workflow hängt am Ende des Workflows `CI` (`workflow_run`). Der erste Job
*Release planen* (`tool/release/plan_release.sh`) veröffentlicht nur, wenn

- der CI-Lauf, der ihn gestartet hat, ein grüner Lauf für einen **Push** auf
  `master` dieses Repos war. CI-Läufe von PRs, aus Forks und von Hand
  gestartete CI-Läufe lösen nie einen Release aus,
- Releases nicht pausiert sind,
- der geprüfte Commit noch Teil von `master` ist und
- auf `master` mindestens ein unveröffentlichtes Fragment liegt.

Veröffentlicht wird der `master`-Stand zum Zeitpunkt des Laufs, sofern die CI
dafür grün ist (CI-Prüfung unten). Das ist meist der gemergte Commit selbst.

**Mehrere Merges kurz nacheinander:** Jeder Merge bekommt seine eigene CI und
danach seinen eigenen Release-Lauf. Release-Läufe laufen nacheinander, nie
gleichzeitig (Concurrency-Gruppe `deploy-release`); ein laufender Release wird
nie abgebrochen. Es wird nie ein älterer Stand veröffentlicht als der neueste
geprüfte, und jeder Stand höchstens einmal:

- Ist `master` beim Start eines Laufs schon weitergezogen, plant er mit dem
  neuen Stand. Läuft dessen CI noch (oder ist sie rot), endet er ohne
  Release; der Lauf nach der neueren CI übernimmt. Ist sie schon grün,
  veröffentlicht er den neuen Stand, und der spätere Lauf findet kein Fragment
  mehr.
- Zieht `master` weiter, während ein Lauf schon läuft, veröffentlicht er
  nicht (vor dem Versions-Commit geprüft, und der Push des Versions-Commits
  geht ohne `--force`). Es zählt der neueste Merge, der nicht nur Doku
  ändert:
  - ein Merge mit CI oder ein Versions-Commit: Der Lauf endet grün, der
    neuere Merge übernimmt nach seiner grünen CI (ist sie rot, gehen die
    Fragmente mit dem nächsten grünen Merge raus),
  - ein Merge mit `[skip ci]`: Der Lauf bricht mit Meldung ab, denn ohne CI
    startet nichts mehr einen Release. CI von Hand starten und danach einen
    Release von Hand, oder auf den nächsten grünen Merge warten,
  - nur Doku-Commits (die keine CI bekommen): Der Lauf bricht mit Meldung
    ab; „Re-run all jobs“ plant dann mit dem neuen Stand.
- GitHub hält je Gruppe nur den neuesten **wartenden** Lauf. Ein neuer
  Release nach dem Merge ersetzt also einen wartenden, nie den laufenden.
  Das schadet nicht, weil der neue Lauf mit dem dann aktuellen `master`
  plant und alle Fragmente mitnimmt. Releases von Hand (auch `skip_version`)
  haben eine eigene Warteschlange (`deploy-manual`) und verdrängen nie einen
  wartenden Release nach dem Merge (siehe „Gleichzeitige Läufe“).
- **„Re-run“ eines älteren grünen CI-Laufs** eines Pushs startet einen Lauf
  wie ein Merge. Er veröffentlicht den `master`-Stand von jetzt (nur mit
  Fragment und grüner CI dafür), nie den älteren Commit dieses CI-Laufs.

**Kein Release ohne Ende:** Der Versions-Commit wird mit dem `GITHUB_TOKEN`
gepusht und startet deshalb selbst keine CI. Der Release startet die CI für
den Versions-Commit von Hand (`workflow_dispatch`), damit `master` geprüft
bleibt. Ein solcher CI-Lauf löst nie einen Release aus (nur Push-Läufe tun
das); außerdem hat der Versions-Commit alle Fragmente gelöscht, ein weiterer
Lauf fände also nichts zu veröffentlichen.

**Pausieren:** Repository-Variable `AUTO_RELEASES` auf `off` setzen
(*Settings → Secrets and variables → Actions → Variables*, oder
`gh variable set AUTO_RELEASES --body off -R FECGSpeyer/attendix`). Merges
sammeln ihre Fragmente dann wieder nur. Zum Fortsetzen die Variable löschen
oder auf einen anderen Wert setzen. Der nächste grüne Merge nimmt alle
gesammelten Fragmente mit; ohne neuen Merge einen Release von Hand starten.
Releases von Hand gehen auch während der Pause.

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
von Hand (skip_version)“ bzw. „Release nach Merge: …“. CI-Läufe, die keinen
Release auslösen können (rot, abgebrochen, von Hand gestartet), erscheinen als
„Ohne Release (CI …)“ mit übersprungenen Jobs.

Ein Release von Hand nimmt den Commit, auf dem er gestartet wurde. Hat ein
Release davor `master` inzwischen nur um seinen Versions-Commit weitergebracht,
nimmt er diesen Stand (ohne Fragmente endet er grün, „schon alles
veröffentlicht“; mit `skip_version` rollt er ihn aus). Kamen andere Commits
dazu, bricht er ab und muss für den neuen Stand neu gestartet werden.

## Was der Release-Lauf tut

1. **CI-Prüfung** (`tool/release/ci_gate.sh`): Veröffentlicht wird genau der
   `master`-Commit, den der Lauf am Anfang festlegt (von Hand: der Commit beim
   Start; nach einem Merge: der `master`-Stand beim Start des Laufs). Später
   gemergte Commits gehören nicht dazu; ist `master` bis zum Versionsschritt
   weitergezogen, veröffentlicht der Lauf nicht (siehe oben). Die CI für diesen Commit muss grün
   abgeschlossen sein. Es zählen nur CI-Läufe dieses Repos auf `master`, die
   durch einen Push oder von Hand gestartet wurden (keine PR-Läufe).
   - Grün heißt: Der CI-Lauf ist abgeschlossen, alle Jobs (Analyze, Tests,
     Build web) sind fertig, mindestens einer war erfolgreich und keiner ist
     rot. Gibt es mehrere CI-Läufe für denselben Commit, entscheidet der
     neueste; läuft er noch, gilt die CI als laufend, auch wenn ein älterer
     Lauf grün oder rot war. Ausnahme nach einem Merge: Läuft als neuester
     eine von Hand gestartete CI, zählt die CI des Pushs (nur sie startet
     nach ihrem Ende einen Release). Gibt es keine, bricht der Lauf mit
     Meldung ab; nach dem grünen Ende der CI „Re-run all jobs“ wählen.
   - Das Test-Dashboard veröffentlicht ein eigener Workflow (*Publish Test
     Dashboard*, nach jeder CI eines Pushs auf `master`). Er ändert das
     Ergebnis der CI nie, auch wenn er rot ist oder ersetzt wird.
   - Commits, die nur Doku ändern (`*.md`, `docs/`), bekommen keine CI; für
     sie zählt der Commit davor.
   - Ein `Version x.y.z`-Commit des Workflows, der nur die Versionsdateien
     ändert, zählt mit dem Commit davor als geprüft, solange seine eigene CI
     noch läuft oder fehlt. Ist sie rot, stoppt der Release.

   Nach einem Merge enden „CI läuft noch“, „CI rot“ und „kein CI-Lauf“ grün
   ohne Release (die rote CI meldet sich selbst; eine laufende CI eines Pushs
   startet nach ihrem Ende den nächsten Lauf). Bei „CI rot“ und „kein
   CI-Lauf“ warnt der Lauf, dass die Fragmente bis zum nächsten grünen Merge
   liegen bleiben. Nur wenn die GitHub-API nicht antwortet,
   bricht der Lauf ab; dann „Re-run all jobs“. Ein Release von Hand stoppt in
   allen diesen Fällen. Auswege:
   - **Kein CI-Lauf** für einen Commit mit Code (z. B. `[skip ci]`): Der
     nächste grüne Merge nimmt alles mit. Sonst CI von Hand starten,
     `gh workflow run CI -R FECGSpeyer/attendix --ref master`, und nach grüner
     CI einen Release von Hand starten (die von Hand gestartete CI löst selbst
     keinen Release aus).
   - **CI rot** nach einem vorübergehenden Fehler: im CI-Lauf „Re-run failed
     jobs“ (oder `gh run rerun --failed <id> -R FECGSpeyer/attendix`), sonst
     erst den Fehler beheben. Wird die wiederholte CI eines Pushs grün,
     startet der Release von selbst.
   - **CI läuft noch:** Release von Hand: abwarten, dann erneut starten.
     Nach einem Merge: kein Fehler, der Lauf nach dieser CI übernimmt.
2. **Version:** `tool/release/release_version.py` macht aus allen gesammelten
   Fragmenten eine Version (größter Bump), erhöht `pubspec.yaml`,
   `AppConstants.appVersion` und `assets/version_history.json` und löscht die
   Fragmente. Der Commit `Version x.y.z` geht direkt auf `master`. Ohne
   Fragmente (nur von Hand möglich) bleibt die Version gleich. Danach startet
   der Lauf die CI für den Versions-Commit (ein Push des Workflows löst selbst
   keine CI aus; diese CI löst keinen weiteren Release aus).
3. **Web:** Build und Veröffentlichung auf Cloudflare Pages (Production) und dem
   eigenen Server. Direkt davor prüft der Lauf, dass auf `master` keine neuere
   Version liegt; so setzt auch „Re-run failed jobs“ eines alten Laufs die
   Seite nie auf einen älteren Stand zurück.
4. **TestFlight:** Läuft automatisch mit. Xcode Cloud (`iOS TestFlight` und
   `macOS TestFlight`) startet bei einer Änderung an `pubspec.yaml` auf
   `master`, also genau beim Commit `Version x.y.z` ([xcode-cloud.md](xcode-cloud.md)).
   Mit `skip_version` oder ohne Fragmente entsteht kein solcher Commit und
   damit kein neuer TestFlight-Build.
5. **Windows-App:** Job „Windows-App“ baut neben dem Web-Deploy den Installer
   und die ZIP und legt das GitHub-Release `v<Version>` an (bei `skip_version`
   werden die Dateien des vorhandenen Release ersetzt, bei `dry_run` nur
   gebaut). Scheitert er, ist das Web trotzdem draußen; „Re-run failed jobs“
   holt ihn nach ([windows.md](../windows.md)).

Scheitert ein Release nach dem Versions-Commit (z. B. beim Hochladen), sind die
Fragmente schon verbraucht, und kein späterer Merge rollt den Stand von selbst
aus (es sei denn, er bringt ein neues Fragment mit): Den fehlgeschlagenen Lauf
mit „Re-run failed jobs“ wiederholen oder einen Release von Hand mit
`skip_version` starten.

**`dry_run`** baut den geprüften Stand **vor** dem Versions-Commit (der
Versions-Commit entsteht nur lokal im Lauf, die Zusammenfassung zeigt ihn).
Die gebaute App trägt also noch die alte Versionsnummer.

**Gleichzeitige Läufe:** Ein laufender Release wird nie abgebrochen. Releases
nach dem Merge haben eine Warteschlange (`deploy-release`, siehe „Mehrere
Merges kurz nacheinander“), Releases von Hand eine eigene (`deploy-manual`):
Ein Release von Hand verdrängt also nie einen wartenden Release nach dem
Merge, und umgekehrt. Ein neuer Release von Hand ersetzt aber einen
wartenden Release von Hand (er steht dann als abgebrochen in der Liste; bei
Bedarf neu starten). Laufen ein Release von Hand und einer nach dem Merge
gleichzeitig, kommt nur ein Versions-Commit auf `master` (Push ohne
`--force`); bringt der andere `master` vorher weiter, bricht der Release von
Hand mit Meldung ab („master hat sich seit dem Start geändert“) und kann
danach neu gestartet werden. Das Veröffentlichen selbst (Job
*build-and-deploy*) läuft für Production nie doppelt, auch nicht bei „Re-run
failed jobs“ während eines anderen Release, und setzt die Seite nie auf eine
ältere Version zurück. Probeläufe (`dry_run`) haben eine eigene
Warteschlange und verdrängen keinen wartenden Release.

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
      auch mit der heute veröffentlichten App nutzbar. Da jeder grüne Merge
      veröffentlicht, heißt das: vor dem Merge einspielen, oder den Merge
      zurückhalten bzw. Releases pausieren (`AUTO_RELEASES=off`).
- [ ] Release von Hand: Der Owner hat dem vorgeschlagenen Zeitpunkt und Inhalt
      zugestimmt. Für Releases nach dem Merge gilt seine Zustimmung als
      erteilt; was mit Fragment auf `master` gemergt wird, geht nach grüner CI
      raus.
