# Changelog-Fragmente

Jeder PR legt hier **eine** Datei an statt die Version selbst zu erhöhen:

```json
// changelog/unreleased/<kurzer-name>.json
{"bump": "minor", "changes": ["✨ Neue Feature-Beschreibung"]}
```

- `bump`: `minor` (Feature) oder `patch` (Fix, Standard).
- `changes`: Zeilen für `assets/version_history.json`.

Nach dem Merge bleiben die Fragmente hier liegen; ein Merge veröffentlicht
nichts (nur ein Merge, der `pubspec.yaml` selbst ändert, startet Xcode Cloud). Erst beim nächsten Release (fest um 12 und 17 Uhr, wenn die CI grün ist, oder
auf Anforderung des Owners, siehe [`docs/release/release.md`](../../docs/release/release.md))
fasst der Deploy-Workflow alle gesammelten Fragmente zu einer Version zusammen
(`tool/release/release_version.py`), erhöht `pubspec.yaml` und
`AppConstants.appVersion`, schreibt den Eintrag in
`assets/version_history.json` und löscht die Fragmente.
