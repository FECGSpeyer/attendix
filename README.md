# Attendix

Flutter-App für Anwesenheits-Tracking (Orchester, Chöre, Gruppen) mit Supabase als Backend.
Läuft als PWA im Browser sowie nativ auf iOS, Android und macOS.

## App selbst bauen

### Voraussetzungen (alle Plattformen)

1. **Flutter SDK** (stable, mindestens 3.47, die CI nutzt 3.47.9). `flutter doctor` zeigt, was für die jeweilige Plattform noch fehlt.
2. **Abhängigkeiten holen:**
   ```bash
   flutter pub get
   ```
   Die generierten Freezed/JSON-Dateien sind eingecheckt. `dart run build_runner build --delete-conflicting-outputs` ist nur nach Model-Änderungen nötig.
3. **Supabase-Konfiguration:** `.env.example` nach `.env` kopieren und `SUPABASE_URL` und `SUPABASE_ANON_KEY` eintragen. Danach:
   ```bash
   bash tool/write_app_env.sh
   ```
   Das Skript erzeugt `.env.app`, die einzige Env-Datei, die in die App gepackt wird. Sie enthält nur die Client-Schlüssel (URL, Anon-Key, optional Demo-Zugang). Ohne `.env.app` bricht jeder Build mit „No file or variants found for asset: .env.app“ ab. Beide Dateien sind in `.gitignore` und gehören nicht ins Repo. Server-Schlüssel wie der Service-Role-Key dürfen nie in `.env.app` landen.

### Web (PWA)

```bash
flutter run -d chrome                         # Entwicklung
flutter build web --release --base-href / --no-web-resources-cdn --wasm   # Release nach build/web
dart run tool/web/write_service_worker.dart build/web                      # eigener Service Worker (Offline-Start)
```

Der Build enthält eine WebAssembly- und eine JavaScript-Variante; Flutter wählt pro Browser (Chrome/Edge und Safari ab 26.2 WebAssembly, sonst JavaScript). Beide Teile sind für den Offline-Start der installierten App nötig: `--no-web-resources-cdn` legt CanvasKit/Skwasm in den eigenen Build, statt sie vom Google-CDN zu laden, und der zweite Befehl ersetzt den Service Worker von Flutter 3.47, der sich nur selbst abmeldet.

Jeder grüne Merge auf `master` ohne `[skip ci]` mit mindestens einem Changelog-Fragment wird veröffentlicht: Nach grüner CI erzeugt `.github/workflows/deploy-cloudflare.yml` die neue Version, veröffentlicht Web (Cloudflare Pages und eigener Server) und stößt über den Versions-Commit TestFlight an (Ablauf in [`docs/release/release.md`](docs/release/release.md), Pause über die Repository-Variable `AUTO_RELEASES=off`). Eine Vorschau eines PRs auf Cloudflare Pages gibt es mit dem Label `preview`.

### macOS (Desktop)

Voraussetzungen: Mac mit Xcode und CocoaPods.

```bash
flutter build macos --release
cp -r build/macos/Build/Products/Release/Attendix.app /Applications/
open /Applications/Attendix.app
```

Bekannte Eigenheiten:
- **Xcode 27:** Das Deployment-Target muss mindestens **macOS 12.0** sein. Im Repo steht noch 10.15 (`macos/Podfile` und `MACOSX_DEPLOYMENT_TARGET` in `macos/Runner.xcodeproj`), das muss lokal auf 12.0 angehoben werden.
- **Nur arm64:** Der Universal-Build (x86_64 + arm64) scheitert unter Xcode 27 an der Architektur-Prüfung. Für Apple-Silicon-Macs nur arm64 bauen (z. B. in Xcode unter *Build Settings → Architectures* bzw. `ARCHS = arm64`).
- `macos/Runner/Release.entitlements` braucht `com.apple.security.network.client`, sonst hat die App kein Netzwerk (ist bereits gesetzt).

### iOS

Voraussetzungen: Mac mit Xcode und CocoaPods, Apple-Developer-Account.

1. `ios/Runner.xcworkspace` in Xcode öffnen und unter *Runner → Signing & Capabilities* das eigene **Apple-Team** wählen. Bundle-ID ist `io.stephanus.attendix` (wie die Ionic-App, auch auf Android); mit einem anderen Team muss die Bundle-ID ggf. angepasst werden.
2. Bauen und installieren:
   ```bash
   flutter build ios --release
   flutter devices                               # Device-ID finden
   xcrun devicectl device install app --device <DEVICE-ID> build/ios/iphoneos/Runner.app
   ```
   Alternativ direkt `flutter run --release -d <DEVICE-ID>`.

Hinweise:
- Auf dem iPhone muss der Entwicklermodus an sein (*Einstellungen → Datenschutz & Sicherheit → Entwicklermodus*). Beim ersten Mal das Zertifikat unter *Einstellungen → Allgemein → VPN & Geräteverwaltung* vertrauen.
- Debug-Builds starten nur über Flutter oder Xcode. Für eine App, die eigenständig startet, immer `--release` bauen.
- Mindestversion ist iOS 15.0.
- Push braucht `ios/Runner/GoogleService-Info.plist` aus Firebase (nicht im Repo, siehe [docs/push-setup.md](docs/push-setup.md)). Ohne die Datei läuft die App, nur ohne Push. Live Activities: [docs/live-activity-setup.md](docs/live-activity-setup.md).

### Android

Voraussetzungen: **Java 17** (JDK) und das **Android-SDK** (z. B. über Android Studio), `ANDROID_HOME` gesetzt bzw. `flutter config --android-sdk <pfad>`.

```bash
flutter build apk --release                   # APK nach build/app/outputs/flutter-apk/
flutter install                               # auf ein per USB verbundenes Gerät
```

Hinweise:
- Auf dem Gerät USB-Debugging aktivieren (*Entwickleroptionen*).
- Der Release-Build wird derzeit mit dem Debug-Schlüssel signiert. Das reicht zum Testen, für den Play Store braucht es eine eigene Signing-Konfiguration in `android/app/build.gradle.kts`.
- Push braucht `android/app/google-services.json` aus Firebase (nicht im Repo, siehe [docs/push-setup.md](docs/push-setup.md)). Ohne die Datei baut und läuft die App, nur ohne Push; Gradle gibt dann eine Warnung aus.

### Windows

Nur auf einem Windows-Rechner mit Visual Studio („Desktopentwicklung mit C++“):

```bash
flutter build windows --release               # build/windows/x64/runner/Release/Attendix.exe
```

CI baut die App bei PRs, die sie betreffen; jeder Release veröffentlicht Installer und ZIP als GitHub-Release. Details, Unterschiede zur Mac-App und was noch fehlt: [docs/windows.md](docs/windows.md).

### Linux

Der Projektordner `linux/` existiert (`flutter build linux`), das Ziel wird aber nicht getestet.

## Entwicklung

```bash
# Code analysieren (wie in CI)
dart analyze lib/ test/ tool/ scripts/ patrol_test/ --fatal-infos --fatal-warnings

# Alle Tests inkl. UI-Layout-Invariants ausführen
flutter test

# Interaktives Test-Dashboard (Übersicht aller 4 Test-Schichten, Feature-Matrix & Goldens)
python3 tool/testing/generate_test_dashboard.py --open
```

Online-Dashboard nach jedem Push auf `master`: <https://fecgspeyer.github.io/attendix/> (Details in [docs/testing.md](docs/testing.md)).

### Projektstruktur

- `lib/core/` – Konfiguration, Domänen-Logik (`core/logic/`), Provider, Router, Services, Theme & Utils
- `lib/data/` – Freezed-Models und Mandanten-Repositories (`data/repositories/`)
- `lib/features/` – Feature-First-Domänen (`today`, `attendance`, `people`, `songs`, `settings`, `planning`, `team_organization`, `assistant`, `profile`, `statistics`, …)
- `lib/shared/` – App-Shell (`shared/shell/`) und Design-System-Bausteine (`shared/widgets/components/`, `shared/widgets/adaptive/`, `shared/widgets/layout/`)
- `test/`, `patrol_test/` – Unit-, Widget-, Security- und E2E-Tests
- `supabase/`, `functions/`, `deploy/` – Edge Functions, SQL, Cloudflare Function und VPS-Setup
- `tool/`, `scripts/` – Entwickler-, Release- und Store-/Xcode-Cloud-Skripte

Weitere Hinweise für Entwickler stehen in [CLAUDE.md](CLAUDE.md).

## Dokumentation

- [Handbuch zum neuen Design (Beta)](docs/beta/README.md): Überblick, Rollen und Aufgaben je Rolle („Ich möchte …“).
- [So ist die Beta gebaut](docs/beta/entwickler.md): Aufbau im Code und Regeln für Änderungen.
- [Alle Dokumente](docs/README.md): Einrichten, Betrieb, Sicherheit.

## Lizenz

Alle Rechte vorbehalten (*All Rights Reserved*) — siehe [LICENSE](LICENSE). Die Nutzung, Vervielfältigung, Veränderung, Weiterverbreitung, das Hosting und der Verkauf dieser Software sind ohne ausdrückliche schriftliche Erlaubnis der Rechteinhaber nicht gestattet.
