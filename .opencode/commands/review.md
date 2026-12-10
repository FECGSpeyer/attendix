---
description: Startet flutter-reviewer und code-reviewer parallel für die aktuellen Änderungen.
---

Führe ein umfassendes Code Review der aktuellen Änderungen (oder des angegebenen Scopes: `$ARGUMENTS`) durch.

### Schritt 1: Geänderte Dateien bestimmen
Ermittle die relevanten Dateien via `git diff --name-only HEAD` und `git diff --staged --name-only` (oder nutze `$ARGUMENTS`, falls explizit Dateien/Features genannt wurden).

### Schritt 2: Beide Reviewer parallel starten
Starte **in einer einzigen Antwort parallel** beide Subagents über das `subagent`-Tool:
1. **`flutter-reviewer`**: Prüfe die Dateien auf Multi-Tenant-Sicherheit (`tenantId`-Filter, kein Repository-Bypass, kein `tenant.id!`), Riverpod-Patterns, Async/Mounted-Handling und PWA-Kompatibilität.
2. **`code-reviewer`**: Prüfe die Dateien gegen `AGENTS.md` und `CLAUDE.md` (Changelog-Fragment unter `changelog/unreleased/`, keine manuelle Versionserhöhung, `docs/beta/`-Konsistenz, öffentliches Repo, Randfälle, Tests).

### Schritt 3: Konsolidiertes Ergebnis
Fasse die Ergebnisse beider Reviewer ohne Duplikate zusammen, sortiert nach:
1. **🔴 Kritisch** (sofort beheben)
2. **🟠 Hoch** (vor Commit beheben)
3. **🟡 Mittel** (empfohlen)
4. **⚪ Niedrig** (optional)
