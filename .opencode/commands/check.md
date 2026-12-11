---
description: Führt die lokalen Attendix-CI-Checks aus (dart analyze, Changelog-Check, App-Text-Check und relevante Tests).
---

Führe die lokalen CI-Checks für das Attendix-Projekt aus und fasse das Ergebnis kompakt zusammen.

1. **Statische Analyse (wie in CI):**
   ```bash
   dart analyze lib/ test/ tool/ scripts/ patrol_test/ --fatal-infos --fatal-warnings
   ```
2. **Changelog-Fragmente prüfen** (sie sammeln sich bis zum nächsten Release, siehe `docs/release/release.md`):
   ```bash
   python3 tool/release/release_version.py --check
   ```
3. **Beta-Doku & App-Texte prüfen:**
   ```bash
   python3 tool/docs/check_app_texts.py --strict
   ```
4. **Tests:**
   - Falls `$ARGUMENTS` angegeben wurde, führe `flutter test $ARGUMENTS` aus.
   - Sonst ermittle geänderte Dateien über `git status --short` / `git diff --name-only HEAD` und führe die zugehörigen Tests aus (bzw. bei keinen lokalen Änderungen frage kurz, ob die komplette `flutter test`-Suite laufen soll).

Berichte pro Check klar mit ✅/❌ und den konkreten Fehlern (Datei:Zeile), falls etwas fehlschlägt.
