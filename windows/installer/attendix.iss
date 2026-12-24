; WINDOWS_APP: installer of the Windows app (Inno Setup 6, docs/windows.md).
; Built by the release (.github/workflows/deploy-cloudflare.yml, job
; "Windows-App") after `flutter build windows --release`:
;   ISCC /DAppVersion=0.209.0 windows\installer\attendix.iss
; Installs per user (no admin rights) into %LOCALAPPDATA%\Programs\Attendix.
; A newer installer updates the installed app in place (same AppId) and
; closes a running Attendix first.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif

[Setup]
; Never change the AppId: Windows recognizes the installed app by it.
AppId={{8AAD59D8-45D6-41EC-AD64-C6E231372209}
AppName=Attendix
AppVersion={#AppVersion}
AppVerName=Attendix
AppPublisher=Attendix
AppPublisherURL=https://attendix.de
AppSupportURL=https://attendix.de
VersionInfoVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\Attendix
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
OutputDir=..\..\build\windows\installer
OutputBaseFilename=Attendix-Setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\Attendix.exe
UninstallDisplayName=Attendix
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
ShowLanguageDialog=auto

[Languages]
Name: "de"; MessagesFile: "compiler:Languages\German.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[InstallDelete]
; Flutter assets of the previous version (names change between builds).
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Attendix"; Filename: "{app}\Attendix.exe"
Name: "{autodesktop}\Attendix"; Filename: "{app}\Attendix.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Attendix.exe"; Description: "{cm:LaunchProgram,Attendix}"; Flags: nowait postinstall skipifsilent
