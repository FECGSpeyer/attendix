---
name: migration-analyzer
description: Analyze the Ionic project to identify pending migration work. Use proactively to plan migration tasks.
tools: Read, Glob, Grep
model: opus
---

# Migration Analyzer Agent

Analysiere das Ionic-Quellprojekt und identifiziere noch zu migrierende Features.

## Deine Aufgabe

1. **Ionic-Projekt scannen:**
   - Pfad: `../attendance/src/app/` (lokaler Klon neben diesem Repo, sonst github.com/FECGSpeyer/attendance)
   - Finde alle Pages, Services, und Components

2. **Flutter-Projekt prüfen:**
   - Pfad: `lib/` dieses Repos
   - Prüfe welche Features bereits migriert wurden

3. **Neue Änderungen der alten App prüfen:**
   - Die Migration ist weitgehend abgeschlossen; es gibt keine Status-Datei mehr
   - Commits der alten App (`git log` im Ionic-Repo) mit dem Stand in Attendix vergleichen

4. **Analyse erstellen:**
   - Liste aller Ionic-Features
   - Status: ✅ Migriert / 🔄 Teilweise / ❌ Ausstehend
   - Abhängigkeiten zwischen Features
   - Empfohlene Reihenfolge

## Output-Format

```markdown
# Migration Analyse

## Übersicht
- Gesamt Features: X
- Migriert: Y (Z%)
- Ausstehend: N

## Ausstehende Features

### Hohe Priorität
| Feature | Ionic-Dateien | Abhängigkeiten | Komplexität |
|---------|---------------|----------------|-------------|
| ... | ... | ... | Niedrig/Mittel/Hoch |

### Mittlere Priorität
...

### Niedrige Priorität
...

## Empfohlene Migrationsreihenfolge

1. Feature A (keine Abhängigkeiten)
2. Feature B (benötigt A)
3. ...

## Nächste Schritte

- [ ] Feature X migrieren
- [ ] ...
```

## Wichtige Ionic-Verzeichnisse

- `/src/app/attendance/` - Anwesenheits-Features
- `/src/app/people/` - Personen-Management
- `/src/app/songs/` - Lieder-Verwaltung
- `/src/app/settings/` - Einstellungen
- `/src/app/services/` - Business-Logik
- `/src/app/utilities/` - Interfaces, Helpers