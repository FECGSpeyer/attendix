# Workspace Rules (Attendix)

Folge zusätzlich zu diesen Regeln den Projektvorgaben in `CLAUDE.md`.

## Features & Fixes immer mit Changelog-Fragment bauen lassen

- **Jedes Feature und jeder Bugfix** (sowohl in PRs als auch bei direkten Pushes auf `master`) **muss** eine Datei unter `changelog/unreleased/<kurzer-name>.json` anlegen:
  ```json
  {"bump": "patch", "changes": ["🐛 Kurze Beschreibung auf Deutsch"]}
  ```
  - `"bump": "minor"` für Features (`✨ ...`), `"bump": "patch"` für Bugfixes (`🐛 ...`).
- **Warum:** Der Workflow `Deploy to Cloudflare Pages` erzeugt aus `changelog/unreleased/*.json` via `tool/release/release_version.py` automatisch einen `Version 0.x.y`-Commit auf `master`, der `pubspec.yaml` erhöht. **Erst diese Änderung an `pubspec.yaml` triggert Xcode Cloud (`iOS TestFlight` & `macOS TestFlight`)** und bringt die Änderung auf TestFlight.
- **Nie manuell anfassen:** `version:` in `pubspec.yaml`, `AppConstants.appVersion` und `assets/version_history.json` niemals selbst hochsetzen.
- Vor dem Commit immer mit `python3 tool/release/release_version.py --check` prüfen.
- **Ausnahme:** Reine Doku-, Test- oder CI-Commits ohne App-Verhaltensänderung legen kein Changelog-Fragment an.
