---
name: review-code
description: Run the two parallel reviews for a change (one Opus review with test runs using the flutter-reviewer checklist, plus Gemini 4 Neon as second opinion). Use after completing features or before opening/merging a PR.
argument-hint: [optionale Datei-/Feature-Beschreibung]
disable-model-invocation: false
allowed-tools: Read, Glob, Grep, Bash, Agent, TaskCreate, TaskUpdate, TaskList
---

# Code Review Workflow

Zwei Reviews, **gleichzeitig** gestartet (Regel: `~/privateRepos/CLAUDE.md`, „Ablauf bei PRs“).
Reine Doku-PRs brauchen kein Review.

**Scope:** $ARGUMENTS

---

## SCHRITT 1: Änderung festhalten

```bash
git fetch -q origin master
git diff --name-only origin/master...HEAD
git diff origin/master...HEAD > /tmp/review-$(git rev-parse --short HEAD).diff
```

Falls $ARGUMENTS spezifische Dateien/Features nennt, diese priorisieren.
Kritisch ist ein PR, wenn er Auth, Mandanten (tenantId, RLS), API/Edge Functions oder Geld berührt.

## SCHRITT 2: Beide Reviews in EINER Nachricht starten

### Review 1: Opus mit Testläufen

`Agent(subagent_type="general-purpose", model="opus", effort="xhigh")`, bei kritischen PRs `effort="max"`. Prompt sinngemäß:

> Prüfe den Diff in `<diff-datei>` (Dateien: [DATEILISTE]) auf Fehler. Nutze `.claude/agents/flutter-reviewer.md` als Prüfliste (tenantId-Filter auf jeder Query, WithTenant-Repositories, Riverpod-Konventionen, Freezed, PWA-try-catch) und `CLAUDE.md` für die Projektregeln (deutsche Labels, Changelog-Fragment, Beta-Doku, keine Versionsnummer). Lass `dart analyze lib/ test/ tool/ scripts/ patrol_test/ --fatal-infos --fatal-warnings` und die betroffenen Tests (`flutter test <ordner>`, bei UI zusätzlich `test/ui/`) laufen. Stelle verdächtige Fälle wenn möglich mit einem Test nach. Melde nur echte Befunde mit Datei:Zeile, Schwere und Begründung.

### Review 2: Neon (nur lesend)

Aufruf wie in `~/privateRepos/CLAUDE.md` beschrieben (Antigravity-CLI `agy`, `gemini-4-neon-xhigh`, Plan-Modus, Diff vorher als Datei), im Hintergrund starten (`run_in_background`), dauert 10 bis 20 Minuten. Ist Neon nicht erreichbar: Astra, sonst ein zweiter Opus in frischem Kontext.

## SCHRITT 3: Ergebnisse zusammenführen

1. **KRITISCH** (Security, Datenverlust): Sofort beheben
2. **HOCH** (Fehlverhalten, Architektur-Verletzungen): Vor dem Merge beheben
3. **MITTEL** (Style, Conventions): Empfohlen
4. **NIEDRIG** (Verbesserungen): Optional

Nach den Fixes: Analyze und betroffene Tests erneut laufen lassen. Ein **zweiter Neon-Durchgang nur**, wenn die Fixes mehr als Kleinigkeiten waren (neue Logik, andere Abläufe).

Format:
```
## Code Review Ergebnis

### Kritisch (0)
- keine

### Hoch (N)
- [Datei:Zeile] Beschreibung (Opus/Neon)

### Mittel (N)
- [Datei:Zeile] Beschreibung

### Niedrig (N)
- [Datei:Zeile] Beschreibung
```
