# Release starten

**Jeder grüne Merge bzw. Push auf `master` ohne `[skip ci]` veröffentlicht.**
Sobald die CI für den Push auf `master` grün abgeschlossen ist und mindestens
ein Changelog-Fragment in `changelog/unreleased/` liegt, startet der Workflow
`Deploy to Cloudflare Pages` den Release (Lauf „Release nach Merge: …“):
Version, Web (Cloudflare Pages und eigener Server) und über den
Versions-Commit TestFlight.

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
  geht ohne `--force`). Er endet grün, der neuere Merge übernimmt. Kamen in
  der Zeit nur Doku-Commits dazu (die keine CI bekommen), bricht er mit
  Meldung ab; „Re-run all jobs“ plant dann mit dem neuen Stand.
- GitHub hält je Gruppe nur den neuesten **wartenden** Lauf. Ein neuer Lauf
  ersetzt also einen wartenden, nie den laufenden. Das schadet nicht, weil
  der neue Lauf mit dem dann aktuellen `master` plant und alle Fragmente
  mitnimmt. Wird dabei ein wartender Release von Hand ersetzt, steht er als
  abgebrochen in der Liste; bei Bedarf neu starten.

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

   Nach einem Merge enden „CI läuft noch“, „CI rot“ und „kein CI-Lauf“ grün
   ohne Release (die rote CI meldet sich selbst; eine laufende CI startet nach
   ihrem Ende den nächsten Lauf). Nur wenn die GitHub-API nicht antwortet,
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
   - Nur *Publish Test Dashboard* rot: Die CI gilt für den Release-Auslöser
     als nicht grün (der Auslöser verlangt einen grünen CI-Lauf). Den Job
     wiederholen oder einen Release von Hand starten; die CI-Prüfung selbst
     wertet diesen Job nicht.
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

Scheitert ein Release nach dem Versions-Commit (z. B. beim Hochladen), sind die
Fragmente schon verbraucht, und kein späterer Merge rollt den Stand von selbst
aus (es sei denn, er bringt ein neues Fragment mit): Den fehlgeschlagenen Lauf
mit „Re-run failed jobs“ wiederholen oder einen Release von Hand mit
`skip_version` starten.

**`dry_run`** baut den geprüften Stand **vor** dem Versions-Commit (der
Versions-Commit entsteht nur lokal im Lauf, die Zusammenfassung zeigt ihn).
Die gebaute App trägt also noch die alte Versionsnummer.

**Gleichzeitige Läufe:** Ein laufender Release wird nie abgebrochen. Releases
nach dem Merge und von Hand teilen sich eine Warteschlange (siehe „Mehrere
Merges kurz nacheinander“). Das Veröffentlichen selbst (Job
*build-and-deploy*) läuft für Production nie doppelt, auch nicht bei „Re-run
failed jobs“ während eines anderen Release. Probeläufe (`dry_run`) haben eine
eigene Warteschlange und verdrängen keinen wartenden Release.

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
