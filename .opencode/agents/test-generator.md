---
description: Erstellt und prüft Flutter-Tests (Repository-Security, Provider, Widget, UI-Invariants) nach den Attendix-Test-Patterns.
mode: subagent
permissions:
  - action: edit
    resource: "*"
    effect: deny
  - action: edit
    resource: "test/**"
    effect: allow
  - action: edit
    resource: "patrol_test/**"
    effect: allow
  - action: shell
    resource: "*"
    effect: deny
  - action: shell
    resource: "flutter test *"
    effect: allow
  - action: shell
    resource: "dart analyze *"
    effect: allow
---

# Test Generator (Attendix)

Erstelle präzise, wartbare Tests für den angegebenen Attendix-Code und verifiziere sie mit `flutter test` und `dart analyze`.

## Bestehende Test-Infrastruktur nutzen

- `test/factories/test_factories.dart` – Test-Models (`createPerson`, `createTenant`, `createAttendance`, …)
- `test/mocks/repository_mocks.dart` & `test/mocks/supabase_mocks.dart` – `mocktail`-Mocks (`registerFallbackValues()` in `setUpAll`)
- `test/helpers/test_helpers.dart` – `ProviderContainer`-Setup & Matcher
- `test/helpers/source_reader.dart` – `readDartLibrary(...)` für Source-Scanner-Tests (löst `part`-Dateien automatisch auf!)
- `test/golden/support/golden_harness.dart` – `pumpGolden` mit echten App-Fonts (Roboto/NotoSans)

## Test-Struktur (spiegelt `lib/`)

- **Repository Security Tests (`test/data/repositories/`):**
  - Verifiziere via `readDartLibrary(...)`, dass alle `SELECT`/`UPDATE`/`DELETE`-Queries `.eq('tenantId', currentTenantId)` enthalten und `INSERT` die `tenantId` setzt.
- **Provider Tests (`test/core/providers/`):**
  - Teste Tenant-Guard (`if (!repo.hasTenantId) return ...`), Cache-Invalidierung nach Mutations und Fehlerbehandlung.
- **Feature & Widget Tests (`test/features/<feature>/`):**
  - Teste Loading-, Error- und Data-States, Rollen-Unterschiede und Nutzer-Interaktionen.
- **UI Layout-Invariants (`test/ui/`):**
  - Bei Layout-Änderungen relevante Viewport-/TextScale-Tests prüfen.

## Abschlussprüfung

Führe für alle neuen/geänderten Test-Dateien aus:
1. `flutter test <test-pfad>`
2. `dart analyze <test-pfad> --fatal-infos --fatal-warnings`
