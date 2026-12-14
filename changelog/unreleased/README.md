# Changelog-Fragmente

Jeder PR legt hier **eine** Datei an statt die Version selbst zu erhöhen:

```json
// changelog/unreleased/<kurzer-name>.json
{"bump": "minor", "changes": ["✨ Neue Feature-Beschreibung"]}
```

- `bump`: `minor` (Feature) oder `patch` (Fix, Standard).
- `changes`: Zeilen für `assets/version_history.json`.

Ist die CI für den Merge auf `master` grün, fasst der Deploy-Workflow alle
gesammelten Fragmente zu einer Version zusammen
(`tool/release/release_version.py`), erhöht `pubspec.yaml` und
`AppConstants.appVersion`, schreibt den Eintrag in
`assets/version_history.json`, löscht die Fragmente und veröffentlicht die
App (siehe [`docs/release/release.md`](../../docs/release/release.md)). Bei
roter CI, `[skip ci]` oder pausierten Releases (`AUTO_RELEASES=off`) bleiben
die Fragmente hier liegen und gehen mit dem nächsten grünen Merge raus.
