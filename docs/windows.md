# Windows-App

Attendix läuft als Windows-App (Windows 10 und 11, x64). Sie ist dieselbe
Flutter-App wie auf Mac, iPhone, Android und im Web; dieser Text beschreibt, was
unter Windows anders ist, wie sie gebaut und ausgeliefert wird und was noch
fehlt. Im Code sind die Stellen mit `WINDOWS_APP` markiert.

## Was die Windows-App wie die Mac-App kann

| Mac-App (`macos/Runner/`) | Windows-App (`windows/runner/`) |
|---|---|
| Fenster merkt Größe und Position (`setFrameAutosaveName`) | `window_state.cpp`: `WINDOWPLACEMENT` in `HKEY_CURRENT_USER\Software\Attendix`, nur wenn der Bildschirm noch angeschlossen ist; maximiert bleibt maximiert |
| Erste Größe passend zum Bildschirm (höchstens 1200 × 820, mittig) | `DefaultWindowFrame`, gleiche Regel |
| Mindestgröße 360 × 560 | `WM_GETMINMAXINFO`, DPI-abhängig |
| `de.attendix/window` › `bringToFront` (nach dem Stimmen-Export aus Sibelius) | gleicher Kanal in `flutter_window.cpp`; holt das Fenster über `AttachThreadInput` nach vorne, sonst blinkt die Taskleiste |
| Nur eine Instanz | Mutex `Local\de.attendix.windows` in `main.cpp`: ein zweiter Start holt das offene Fenster nach vorne (nicht in Debug-Builds, damit `flutter run` neben einer installierten App geht) |
| Werk-Dateien in Sibelius/Word öffnen, „Im Ordner zeigen“ | schon vorher in Dart (`document_opener.dart`, Explorer) |
| Dateien per Drag & Drop | schon vorher (`desktop_drop`) |
| Sibelius-Abgleich der Stimmen | schon vorher; das Sibelius-Plugin selbst gibt es nur für den Mac |
| Audio (Werk-Dateien, Üben) | `just_audio_windows` (Windows Media Foundation); ohne das Paket lief unter Windows gar kein Audio |
| Updates über den App Store | GitHub-Release mit Installer (unten); die App zeigt „Update installieren“ |
| App-Symbol, Name „Attendix“ | `windows/runner/resources/app_icon.ico` (aus `assets/icons/app_icon.png`, abgerundet), `Runner.rc`, `Attendix.exe` |

## Was unter Windows (noch) fehlt

- **Push:** `firebase_messaging` hat keine Windows-Umsetzung. Möglich wäre
  später Windows Push (WNS) über eine eigene Edge Function oder
  Benachrichtigungen, solange die App läuft (Realtime + Windows-Toast).
- **Spracheingabe im Chat-Assistenten:** nur iOS/macOS (`assistant_voice.dart`).
- **Medientasten / Windows-Medienanzeige (SMTC):** `just_audio_windows` schaltet
  sie bewusst ab; die Mac-App hat ebenfalls keine Now-Playing-Anzeige.
  Machbar über `SystemMediaTransportControls` im Runner.
- **Codesignatur:** Installer und `Attendix.exe` sind nicht signiert, daher
  zeigt SmartScreen beim ersten Start „Unbekannter Herausgeber“. Abhilfe:
  Microsoft Store (signiert selbst, für Einzelentwickler kostenlos) oder ein
  Code-Signing-Zertifikat (z. B. Azure Trusted Signing).
- **Microsoft Store / MSIX** und **Deep Links** (`attendix.de/...` öffnet die
  App) sind nicht eingerichtet.

## Bauen

Nur auf einem Windows-Rechner mit Visual Studio („Desktopentwicklung mit C++“):

```bash
flutter build windows --release
# Ergebnis: build/windows/x64/runner/Release/Attendix.exe
bash tool/release/package_windows.sh 0.209.0   # Installer + ZIP (Git Bash, Inno Setup 6)
```

`firebase_core` lädt beim ersten Build das Firebase-C++-SDK (gut 1 GB); der
Build dauert deshalb beim ersten Mal länger.

## CI und Auslieferung

- **CI** (`ci.yml`, Job „Build Windows“): baut und verpackt die App bei jedem
  PR, der `windows/`, `pubspec.*`, das Verpackungs-Skript oder die beiden
  Workflows ändert. Der Installer liegt 7 Tage als Artefakt am Lauf.
- **Release** (`deploy-cloudflare.yml`, Job „Windows-App“): jeder Release baut
  die App mit den echten Werten aus den Secrets und legt ein GitHub-Release
  `v<Version>` an (`Attendix-Setup.exe`, `Attendix-Windows.zip`). Es bleiben
  die neuesten 10. Der Job läuft neben dem Web-Deploy; scheitert er, geht das
  Web trotzdem raus („Re-run failed jobs“ holt ihn nach).
- **Download für Nutzer:** <https://github.com/FECGSpeyer/attendix/releases/latest>,
  direkt: `…/releases/latest/download/Attendix-Setup.exe`. Die Web-App bietet
  ihn im Browser unter Windows an (`native_app_ad.dart`): einmal den Hinweis
  „Attendix gibt es jetzt für Windows“ statt des Store-Hinweises (eigener
  Merker `windows_app_ad_shown`, auch für schon Angemeldete) und dauerhaft
  „Mehr“ › „Windows-App herunterladen“.
- **Installer** (`windows/installer/attendix.iss`, Inno Setup): installiert pro
  Benutzer ohne Adminrechte nach `%LOCALAPPDATA%\Programs\Attendix`, legt die
  Visual-C++-Laufzeit neben die App, schließt eine laufende Attendix vor dem
  Update. Die `AppId` nie ändern.
- **Update-Hinweis:** `StoreUpdateService` fragt beim Start
  `api.github.com/repos/FECGSpeyer/attendix/releases/latest` und vergleicht
  das Tag mit `AppConstants.appVersion`. Ist es neuer, zeigt die App „Update
  installieren“; das lädt den neuen Installer im Browser herunter.

Die Windows-App trägt die interne Version (`appVersion`, 0.x), nicht die
Store-Version der Handy-Apps.
