# Dokumentation

Was wo steht. Für Nutzer und Tester ist das [Handbuch zur Beta](beta/README.md)
der Einstieg, für Entwickler zusätzlich [CLAUDE.md](../CLAUDE.md) und
[So ist die Beta gebaut](beta/entwickler.md).

## Handbuch: Attendix im neuen Design (Beta)

| Seite | Inhalt |
|-------|--------|
| [Übersicht](beta/README.md) | Einstieg, Aufbau der Doku, Regeln |
| [Überblick](beta/ueberblick.md) | Reiter, Verwaltung, Geräte, Begriffe |
| [Rollen](beta/rollen.md) | Wer sieht was, wer darf was, Schalter der Gruppe |
| [Szenarien](beta/szenarien/README.md) | Aufgaben je Rolle mit festen Nummern, zugleich Prüfliste |
| [Nachschlagen](beta/nachschlagen.md) | Alle Einträge der Verwaltung, Terminart, Stichwörter |
| [Für Entwickler](beta/entwickler.md) | Aufbau der Beta im Code, Bausteine, Prüfliste für PRs |

## Einrichten und Betrieb

| Seite | Inhalt |
|-------|--------|
| [README](../README.md) | App bauen: Web, iOS, Android, macOS |
| [Push einrichten](push-setup.md) | Firebase und APNs für iOS und Android |
| [Live Activities](live-activity-setup.md) | Einrichtung in Xcode |
| [Windows-App](windows.md) | Was sie wie die Mac-App kann, Bauen, Installer und Auslieferung |
| [Fehler-Monitoring](error-monitoring.md) | Wie Fehler gemeldet werden |
| [Noten importieren](werke-import.md) | Google-Drive-Link und KI-Vorschläge einrichten |
| [Release starten](release/release.md) | Jeder grüne Merge auf `master` veröffentlicht Web und TestFlight |
| [Updates ohne Store](release/shorebird.md) | Shorebird für iOS und Android |
| [Store-Wechsel](release/store-switch-runbook.md) | Ablauf für den Wechsel von Ionic zu Flutter |
| [Tests](../test/README.md) | Aufbau der Tests, Factories, Mocks |
| [Sol-Postbote](sol-postbote.md) | Ablauf für Reviews über den Sol-Postboten |

## Sicherheit

| Seite | Inhalt |
|-------|--------|
| [RLS-Prüfung](rls-audit.md) | Rollenrechte auf dem Server |
| [Öffentliche Planseiten](security-public-plans.md) | Teilen- und Bearbeiten-Schlüssel |

## Historisch

Diese Dateien zeigen einen früheren Stand und werden nicht mehr gepflegt.

| Seite | Stand |
|-------|-------|
| [archive/MIGRATION.md](archive/MIGRATION.md) | Stand der Migration von Ionic, Februar 2026 |
| [archive/plans/](archive/plans/) | Plan für den Vergleich Ionic und Flutter, Februar 2026 |
| [archive/reports/](archive/reports/) | Ergebnis dieses Vergleichs, Februar 2026 |
| [archive/parity/status/](archive/parity/status/) | Erledigte Punkte aus den Vergleichen mit Ionic |
