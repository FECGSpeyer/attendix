# Attendix - Claude Instructions

## Projekt-Übersicht

- **App:** Flutter-App für Anwesenheits-Tracking und Verwaltung (Orchester, Chöre, Gruppen)
- **Plattformen:** iOS, Android, macOS, Windows und Web (PWA) – Native APIs müssen auf allen Zielen inkl. Web abgesichert sein
- **Migriert von:** Ionic/Angular → Flutter-native Patterns bevorzugen
- **Backend:** Supabase (Auth, Database, Realtime)
- **State Management:** Riverpod
- **Routing:** go_router
- **Models:** Freezed (immutable)

### Stand & Fokus

Die Migration von der alten Ionic-App ([FECGSpeyer/attendance](https://github.com/FECGSpeyer/attendance)) ist weitgehend abgeschlossen. Der Fokus liegt jetzt auf der Weiterentwicklung, vor allem auf besserer UX/UI (Beta-Design, `docs/beta/`).

In der alten App kommen gelegentlich noch Änderungen dazu, die nach Attendix übernommen werden müssen:

1. Neue Commits bzw. den Diff der alten App seit der letzten Übernahme ansehen (`git log`/`git diff` im Ionic-Repo oder auf GitHub).
2. Fachliche Änderung verstehen (Logik, Datenmodell, SQL, Texte) und prüfen, ob Attendix sie schon hat.
3. Auf Flutter-Patterns übertragen, nicht 1:1 kopieren: Repository mit `tenantId`-Filter, Riverpod-Provider, Beta-Komponenten aus `lib/shared/widgets/`, Texte in `lib/l10n/`.
4. Tests ergänzen, betroffenes Szenario in `docs/beta/` anpassen, Changelog-Fragment anlegen (siehe unten).

Hilfen: Skill `ionic-migrate` (einzelnes Feature/eine Änderung übertragen, nutzt den Agent `migration-analyzer`) und Skill `migration-crawl` (Page-für-Page-Vergleich beider Apps, um Lücken zu finden).

## Architektur

```
lib/
├── core/           # Shared: config, constants, logic, providers, router, services, theme, utils
├── data/           # Models (Freezed) + Repositories (Supabase)
├── features/       # Feature-First-Module (today, attendance, people, songs, settings, planning, …)
│   └── <feature>/  #   data/ (Logik & Provider) + presentation/ (pages/, widgets/)
├── l10n/           # Übersetzungen (fragments/ + generated/)
└── shared/         # App-Shell (shell/) + Design-System-Bausteine (widgets/components/, widgets/adaptive/, widgets/layout/, …)
```

Namens- & Clean-Code-Konventionen:
- Sprechende Dateinamen ohne historische `rd_`- oder `*_beta*`-Präfixe; große Seiten/Services werden über `part`-Dateien (`*_actions.dart`, `*_cards.dart`, `*_form.dart`, …) in kohärente Einzelmodule zerlegt.
- `test/helpers/source_reader.dart` (`readDartLibrary`) löst `part`-Direktiven bei Source-Scanner-Tests automatisch mit auf.

Top-Level-Ordner außerhalb von `lib/`:
- `test/`, `patrol_test/` – Unit-, Widget-, Security- und E2E-Tests (`test/helpers/source_reader.dart` folgt `part`-Dateien automatisch)
- `supabase/`, `functions/`, `deploy/` – **alle** Edge Functions (auch die aus der alten App, seit 23.12.2026 hier), SQL-Migrationen, Cloudflare Pages Function & VPS-Deployment (Web: `deploy/vps/web/`, Functions: `deploy/vps/functions/README.md`). Seit 24.12.2026 deployt nur noch dieses Repo die Functions (nach grüner CI auf `master`), das alte Repo nicht mehr: Function-Änderungen nur hier.
- `teams/` – Microsoft-Teams-App (Manifest, Icons, Azure-AD-Einrichtung)
- `tool/` – Entwickler- & CI-Werkzeuge (i18n, Help-Build, Service-Worker, Release-Versionierung, App-Text-Check)
- `scripts/` – Build- & Store-Skripte (inkl. Xcode Cloud `scripts/xcode_cloud_post_clone.sh`)
- `docs/` – Handbuch (`docs/beta/`), Betriebsdoku und historisches Archiv (`docs/archive/`)

## Kritische Regeln

### 1. Multi-Tenant - IMMER tenantId filtern!

```dart
// ✅ Richtig
.eq('tenantId', currentTenantId)

// ❌ Falsch - Sicherheitslücke!
.select('*')  // ohne tenantId Filter
```

### 2. Riverpod Namenskonventionen

```dart
// Daten laden
final playersProvider = FutureProvider<List<Person>>((ref) {...});

// Mit Parameter
final playerByIdProvider = FutureProvider.family<Person?, int>((ref, id) {...});

// Mutations
final attendanceNotifierProvider = NotifierProvider<AttendanceNotifier, AsyncValue<void>>(...);

// Repository mit Tenant
final playerRepositoryWithTenantProvider = Provider<PlayerRepository>((ref) {...});
```

### 3. Freezed / Codegen

Die generierten `*.freezed.dart`- und `*.g.dart`-Dateien sind eingecheckt.
**Wichtig:** Unter Flutter `3.47.9` (`analyzer 7.6.0`) **niemals** `dart run build_runner build --delete-conflicting-outputs` ausführen – der Lauf löscht die generierten Dateien und hängt anschließend. Generierte Model-Pfade und `@freezed`/`@JsonSerializable`-Signaturen ohne kompatibles SDK/Toolchain nicht anfassen.

### 4. UI-Labels auf Deutsch

Anwesenheitsstatus: `Anwesend`, `Abwesend`, `Entschuldigt`, `Verspätet`

### 5. PWA-Kompatibilität

Native APIs (Haptics etc.) immer in try-catch wrappen.

## Wichtige Dateien

| Bereich | Pfad |
|---------|------|
| Providers | `lib/core/providers/*.dart` |
| Repositories | `lib/data/repositories/*.dart` |
| Enums | `lib/core/constants/*.dart` |
| Router | `lib/core/router/app_router.dart` |
| Theme | `lib/core/theme/` |

## Befehle

```bash
# Code analysieren (wie in CI: 0 Errors, 0 Warnings, 0 Infos)
dart analyze lib/ test/ tool/ scripts/ patrol_test/ --fatal-infos --fatal-warnings

# Tests ausführen
flutter test

# Tests mit Coverage
flutter test --coverage

# Security-Tests ausführen
flutter test --name "Multi-Tenant Security"

# UI Layout-Invariants & Design-Guards
flutter test test/ui/

# Interaktives Test-Dashboard öffnen
python3 tool/testing/generate_test_dashboard.py --open

# PWA starten
flutter run -d chrome
```

## Testing

### Test-Struktur

```
test/
├── core/               # Core-, Provider-, Router-, Service- & Theme-Tests
├── data/               # Model- & Repository-Security-Tests
├── features/           # 1:1 Spiegelung von lib/features/ (today, attendance, people, songs, settings, …)
├── shared/             # Shell- & Widget-Tests (spiegelt lib/shared/)
├── ui/                 # Mehr-Viewport-Layout-Invariants (320/390/1280, TextScale 1.6x, Overlaps) & Design-Guards
├── factories/          # Test-Daten Factories
├── fixtures/           # Test-Fixtures
├── golden/             # Golden-Image-Tests
├── helpers/            # Container Setup, Source-Reader, Matchers
└── mocks/              # Supabase & Repository Mocks
```

### Security Tests

Repository-Tests validieren Multi-Tenant Security via Source-Code-Analyse:

```dart
// Alle UPDATE-Operationen müssen tenantId filtern
test('all UPDATE operations include tenantId filter', () {
  final updateQueries = RegExp(...)
      .allMatches(playerRepoSource);

  for (final match in updateQueries) {
    expect(query, contains(".eq('tenantId', currentTenantId)"));
  }
});
```

### Test-Factories

```dart
// Person erstellen
final person = TestFactories.createPerson(id: 1, tenantId: 42);

// Liste erstellen
final persons = TestFactories.createPersonList(10, tenantId: 42);

// Spezielle Varianten
final archived = TestFactories.createArchivedPerson();
final paused = TestFactories.createPausedPerson();
```

### Neue Tests schreiben

**Repository-Tests:**
- Source-Code-Analyse für Security
- Verifiziere `tenantId` Filter auf allen Operationen
- Prüfe `id` UND `tenantId` bei Mutations

**Provider-Tests:**
- Teste Tenant-Guard Pattern (`if (!repo.hasTenantId) return ...`)
- Verifiziere Cache-Invalidierung
- Teste Error-Handling

Mehr Details: `test/README.md`

### Abläufe in der echten App (E2E)

`patrol_test/` bedient die echte App im Browser gegen ein lokales Supabase mit Testdaten (Workflow **E2E**: bei jedem PR die mit `pr` markierten Abläufe, jede Nacht alle). Ein Ablauf trägt die Nummer seines Szenarios aus `docs/beta/` im Namen (`M-01 …`). Ändert ein PR, wie dieses Szenario abläuft, passt er den Ablauf im selben PR an. Details: `docs/testing.md`.

## Vor dem Commit/Push

**WICHTIG:** PRs und direkte Feature-/Fix-Commits erhöhen die Version **nicht** selbst (kein Ändern von `version:` in `pubspec.yaml`, `AppConstants.appVersion` oder `assets/version_history.json`). Sonst kollidiert jeder parallele PR nach jedem Merge.

Stattdessen legt **jeder PR und jeder direkte Feature-/Fix-Commit auf `master`** **eine** Changelog-Datei an, damit die Änderung in die nächste Version kommt (reine Doku-, Test- oder CI-Commits ohne App-Änderung brauchen keine):

```json
// changelog/unreleased/<kurzer-name>.json
{"bump": "minor", "changes": ["✨ Neue Feature-Beschreibung", "🐛 Bug-Fix Beschreibung"]}
```

- `bump`: `minor` für Features, `patch` für Fixes (Standard).
- **Jeder grüne Merge bzw. Push auf `master` ohne `[skip ci]` veröffentlicht** (`docs/release/release.md`): Sobald die CI für den Push grün ist und mindestens ein Changelog-Fragment in `changelog/unreleased/` liegt, startet der Workflow `Deploy to Cloudflare Pages` den Release. Er macht aus allen gesammelten Fragmenten eine Version (`tool/release/release_version.py`): `pubspec.yaml` (inkl. Build-Nummer), `appVersion` und `version_history.json` werden erhöht, die Fragmente gelöscht, dann wird die Web-App veröffentlicht (Cloudflare Pages und eigener Server). Ohne Fragment (reine Doku-, Test- oder CI-Merges), mit roter CI oder bei `[skip ci]` (keine CI) gibt es keinen Release; liegengebliebene Fragmente gehen mit dem nächsten grünen Merge raus. Ist `master` inzwischen weitergezogen, veröffentlicht immer nur der neueste geprüfte Stand. Pause: Repository-Variable `AUTO_RELEASES=off`. Daneben startet der Release-Bot den Workflow von Hand auf `master`, nur auf ausdrückliche Anforderung des Owners und nach dessen Zustimmung (z. B. `skip_version` zum Neu-Ausrollen). **Ausnahme:** Ändert ein Merge `pubspec.yaml` selbst (Pakete, Assets), startet Xcode Cloud zusätzlich sofort einen TestFlight-Build.
- Ein Merge mit Fragment geht also nach grüner CI ohne weiteres Zutun live. Edge Functions (`supabase/functions/`) und SQL-Migrationen (`supabase/migrations/`, Regeln in der README dort) gehen nach grüner CI ebenfalls automatisch auf den VPS. Beides muss rückwärtskompatibel sein (App-Version davor und alte Ionic-Apps laufen weiter). Neue SQL-Änderungen gehören als Migration nach `supabase/migrations/`, nicht mehr nach `supabase/sql/` (nur Geschichte und Rollbacks).
- **Xcode Cloud (`iOS TestFlight` & `macOS TestFlight`)** reagiert auf genau diese Änderung an `pubspec.yaml` auf `master` und baut erst dann eine neue TestFlight-Version – ohne Changelog-Fragment und Release erscheint ein Feature/Fix also nicht in TestFlight.
- Workflows nie selbst starten, um zu veröffentlichen: Das tun nur die Releases nach dem Merge und der Release-Bot nach Zustimmung des Owners.
- In PR-Titel und -Beschreibung keine Versionsnummer nennen.
- PRs bauen keine Cloudflare-Vorschau mehr. Wer eine braucht: Label `preview` an den PR hängen (oder „Run workflow“ auf dem Branch); die URL steht dann im Deploy-Run.
- Ein master-Merge in den PR-Branch ohne Konflikt im eigenen Code braucht kein neues Review, nur grüne CI. Ohne Konflikt muss master vor dem Merge gar nicht reingeholt werden.

**Interne vs. Nutzer-Version:** `appVersion` und `assets/version_history.json` sind die interne Entwicklerhistorie (0.x, Sentry-Release) und werden Nutzern nicht gezeigt. Nutzer sehen `AppConstants.displayVersion` und `assets/version_history_user.json` (weitergeführte Ionic-Historie). Diese beiden nur bei Store-Releases pflegen: `displayVersion` erhöhen und einen Eintrag obendrauf in `assets/version_history_user.json` setzen (oberster Eintrag = `displayVersion`).

## Beta-Dokumentation aktuell halten

`docs/beta/` beschreibt das neue Design (Beta): Überblick, Rollen, Szenarien je Rolle („Ich möchte …“ mit festen Nummern wie `M-02`), Nachschlagen und `entwickler.md` (Aufbau der Beta im Code, Prüfliste für PRs).

- Ändert ein PR, wie eine Aufgabe in der Beta abläuft, passt er das betroffene Szenario im selben PR an. Neue Aufgaben bekommen ein neues Szenario mit der nächsten freien Nummer.
- Texte der App stehen dort in „Anführungszeichen“ und genau wie in `lib/l10n/app_de.arb`. Die CI prüft das (`python3 tool/docs/check_app_texts.py --strict`), dazu Nummern und Links innerhalb der Doku: Wer einen zitierten Text umbenennt, passt die Doku an.
- Das Repo ist öffentlich: keine Zugangsdaten, keine internen Betriebsdetails, keine Sicherheitsbefunde in die Doku.

## Rollen-System

- **Dirigent (conductor):** Vollzugriff
- **Helfer (helper):** Eingeschränkt
- **Spieler (player):** Nur eigene Daten

Prüfung via `role.isConductor`, `role.canSeePeopleTab`, etc.

## App auf Geräte deployen

### iPhone (iOS)

```bash
# 1. Release-Build erstellen
flutter build ios --release

# 2. Auf iPhone installieren und starten (Device-ID anpassen).
#    App-ID ist io.stephanus.attendix auf iOS und Android (ersetzt die Ionic-App)
xcrun devicectl device install app --device 00008120-000C4D5C0205A01E build/ios/iphoneos/Runner.app
xcrun devicectl device process launch --device 00008120-000C4D5C0205A01E io.stephanus.attendix
```

**Voraussetzungen:**
- iPhone per USB verbunden
- Entwicklermodus auf iPhone aktiviert (Einstellungen → Datenschutz & Sicherheit → Entwicklermodus)
- Code Signing in Xcode konfiguriert (Team ausgewählt)
- Beim ersten Mal: Zertifikat auf iPhone vertrauen (Einstellungen → Allgemein → VPN & Geräteverwaltung)

**Wichtig:** Debug-Builds funktionieren nur über Flutter CLI oder Xcode direkt. Für standalone: immer `--release` verwenden.

**Device-ID finden:**
```bash
flutter devices
```

### macOS

```bash
# 1. Release-Build erstellen
flutter build macos --release

# 2. In Applications installieren und starten
cp -r build/macos/Build/Products/Release/Attendix.app /Applications/
open /Applications/Attendix.app
```

**Wichtig:** Die Datei `macos/Runner/Release.entitlements` muss `com.apple.security.network.client` enthalten für Netzwerkzugriff:
```xml
<key>com.apple.security.network.client</key>
<true/>
```

### Windows

Gebaut wird nur auf einem Windows-Rechner (Visual Studio mit „Desktop development with C++“):

```bash
flutter build windows --release
# Ergebnis: build/windows/x64/runner/Release/Attendix.exe
```

CI baut die Windows-App bei PRs, die `windows/`, `pubspec.*` oder die Workflows ändern; jeder Release veröffentlicht Installer (`Attendix-Setup.exe`) und ZIP als GitHub-Release `v<Version>`, die App zeigt dann „Update installieren“. Native Windows-Funktionen stehen in `windows/runner/` (Fenster, `de.attendix/window`, eine Instanz), markiert mit `WINDOWS_APP`. Neue Desktop-Funktionen der Mac-App möglichst auch unter Windows nachziehen. Details: `docs/windows.md`.

## Code Review

Ablauf wie in `~/privateRepos/CLAUDE.md` („Reviews“): Claude entwickelt und reviewt, Modell und Effort nach Claude-Standard.

1. **Jeder PR, der mehr als Doku ändert:** ein Claude-Review mit Testläufen. Es nutzt `.claude/agents/flutter-reviewer.md` als Prüfliste (tenantId-Filter, WithTenant-Repositories, Riverpod, Freezed, PWA) und diese Datei für die Projektregeln, und es lässt `dart analyze` und die betroffenen Tests laufen. Kein zusätzlicher zweiter Claude-Reviewer.
2. **Nur bei komplizierten Änderungen zusätzlich Neon** (Gemini 4 Neon xhigh, nur lesend), gleichzeitig gestartet: Auth, Rollen und Rechte, Mandanten (tenantId, RLS), Edge Functions, SQL-Migrationen, Geld, oder neue Logik und geänderte Abläufe über mehrere Bereiche.

Ein zweiter Neon-Durchgang nur, wenn die Fixes mehr als Kleinigkeiten waren. Ablauf im Detail: Skill `review-code`.

## Weiterführende Dokumentation

Für ausführliche Patterns, Ionic→Flutter Mappings und Code-Beispiele:
→ [.github/copilot-instructions.md](.github/copilot-instructions.md)
