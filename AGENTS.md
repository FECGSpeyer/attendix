# Workspace Rules (Attendix)

Folge zusätzlich zu diesen Regeln den Projektvorgaben in `CLAUDE.md`.

## Features & Fixes immer mit Changelog-Fragment bauen lassen

- **Jedes Feature und jeder Bugfix** (sowohl in PRs als auch bei direkten Pushes auf `master`) **muss** eine Datei unter `changelog/unreleased/<kurzer-name>.json` anlegen:
  ```json
  {"bump": "patch", "changes": ["🐛 Kurze Beschreibung auf Deutsch"]}
  ```
  - `"bump": "minor"` für Features (`✨ ...`), `"bump": "patch"` für Bugfixes (`🐛 ...`).
- **Warum:** Merges auf `master` veröffentlichen nichts, die Fragmente sammeln sich bis zum nächsten Release (Ausnahme: Ein Merge, der `pubspec.yaml` selbst ändert, z. B. Pakete oder Assets, startet Xcode Cloud sofort). Bei einem Release (automatisch um 12:00 und 17:00 Uhr Berliner Zeit (verspätete Läufe holen den Slot bis zu 5 Stunden nach), wenn zum Slot-Zeitpunkt Fragmente auf master lagen und die CI grün ist, sonst vom Release-Bot auf Anforderung des Owners von Hand gestartet, siehe `docs/release/release.md`) erzeugt der Workflow `Deploy to Cloudflare Pages` aus `changelog/unreleased/*.json` via `tool/release/release_version.py` einen `Version 0.x.y`-Commit auf `master`, der `pubspec.yaml` erhöht, und veröffentlicht die Web-App. **Erst diese Änderung an `pubspec.yaml` triggert Xcode Cloud (`iOS TestFlight` & `macOS TestFlight`)** und bringt die Änderung auf TestFlight.
- **Nie selbst veröffentlichen:** Den Deploy-Workflow starten nur die festen Releases und der Release-Bot nach Zustimmung des Owners.
- **Nie manuell anfassen:** `version:` in `pubspec.yaml`, `AppConstants.appVersion` und `assets/version_history.json` niemals selbst hochsetzen.
- Vor dem Commit immer mit `python3 tool/release/release_version.py --check` prüfen.
- **Ausnahme:** Reine Doku-, Test- oder CI-Commits ohne App-Verhaltensänderung legen kein Changelog-Fragment an.

## Vorher-/Nachher-Bilder bei jedem Feature & UI-Fix

- **Bei jedem Feature und jedem Fix mit sichtbarer UI-Änderung** (Seiten, Dialoge, Sheets, Listen, Layout, Farben) **immer** Vorher- und Nachher-Screenshots erstellen (z. B. über `pumpGolden` mit echten App-Fonts aus `test/golden/support/golden_harness.dart` oder per Browser-Screenshot) und dem Nutzer im Artifact-Verzeichnis (`before_after/...png`, eingebunden in ein Markdown-Artifact mit `carousel`) zeigen.
- Vorher-Bild nach Möglichkeit vor dem Editieren aufnehmen (oder aus dem Zustand vor der Änderung rendern); beide Bilder vor der Übergabe kurz prüfen, damit echte Schrift (keine Ahem-Blöcke) sichtbar ist.
- Bei reinen Logik-/Backend-/CI-Änderungen ohne sichtbare UI-Änderung kurz darauf hinweisen, dass es keine visuelle Änderung gibt.

## UI-Vorschläge immer in Bildform

- **Wenn du UI-/UX-Optionen oder Layout-Alternativen vorschlägst**, erstelle immer visuelle Mockups bzw. Screenshots jeder Option (z. B. mit echten App-Tokens und Roboto-Schrift über den Render-Harness im Artifact-Verzeichnis `proposals/...png`, eingebunden als `carousel`-Artifact) statt nur Text-Optionen anzubieten.
- Alle erzeugten Vorschlag-Bilder vor der Übergabe kurz prüfen, damit echte Schrift (keine Ahem-Blöcke) und die jeweilige Platzierung klar erkennbar sind.

