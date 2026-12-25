; exe-vigil.iss — Inno Setup script for the exe Vigil Windows 11 installer.
;
; Compiles to  exe-Vigil-Setup-<version>.exe  with the Inno Setup compiler (iscc).
; Build locally:   iscc /DVigilVersion=1.0.0 packaging\windows\exe-vigil.iss
; Build in CI:     see .github/workflows/release-installers.yml (windows-latest).
;
; Expected layout at compile time (staged by the workflow):
;   dist\windows\artex.exe            the cross-compiled backend (windows/amd64)
;   dist\windows\skills\              bundled skills
;   dist\windows\wordlists\           bundled wordlists (minus the heavy caches)
;   dist\windows\config.example.json
;   packaging\windows\Start-Vigil.ps1 launcher / first-run pre-flight
;   packaging\windows\vigil.ico       app + installer icon
;
; exe Vigil is an AGPL-3.0 fork of ARTEX (https://github.com/BaaRai/ARTEX).

#ifndef VigilVersion
  #define VigilVersion "0.0.0-dev"
#endif

#define AppName       "exe Vigil"
#define AppId         "{{B2E6F4B2-1C3A-4E8D-9F5B-EXEVIGIL0001}"
#define AppPublisher  "exe Cybersecurity Solutions"
#define AppURL        "https://github.com/your-org/exe-vigil"
#define AppExe        "artex.exe"
#define Launcher      "Start-Vigil.ps1"
#define StageDir      "..\..\dist\windows"

[Setup]
AppId={#AppId}
AppName={#AppName}
AppVersion={#VigilVersion}
AppVerName={#AppName} {#VigilVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}/issues
AppUpdatesURL={#AppURL}/releases
DefaultDirName={autopf}\exe Vigil
DefaultGroupName=exe Vigil
DisableProgramGroupPage=yes
LicenseFile=..\..\LICENSE
InfoBeforeFile=..\..\NOTICE
OutputBaseFilename=exe-Vigil-Setup-{#VigilVersion}
OutputDir=..\..\dist\installers
SetupIconFile=vigil.ico
UninstallDisplayIcon={app}\vigil.ico
UninstallDisplayName={#AppName} {#VigilVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
MinVersion=10.0.22000
ChangesEnvironment=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Additional shortcuts:"
Name: "firewall";    Description: "Allow exe Vigil through the Windows Firewall on 127.0.0.1:8787 (local only)"; GroupDescription: "Network:"; Flags: unchecked

[Files]
Source: "{#StageDir}\artex.exe";            DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\config.example.json";  DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\skills\*";             DestDir: "{app}\skills";    Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\wordlists\*";          DestDir: "{app}\wordlists"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "Start-Vigil.ps1";                  DestDir: "{app}"; Flags: ignoreversion
Source: "vigil.ico";                        DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\LICENSE";                    DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\..\NOTICE";                     DestDir: "{app}"; DestName: "NOTICE.txt"; Flags: ignoreversion
Source: "..\..\README.md";                  DestDir: "{app}"; DestName: "README.md";  Flags: ignoreversion

[Icons]
; Start Menu + optional Desktop shortcut launch the pre-flight launcher via PowerShell.
Name: "{group}\exe Vigil"; \
  Filename: "powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\{#Launcher}"""; \
  WorkingDir: "{app}"; IconFilename: "{app}\vigil.ico"; Comment: "Start exe Vigil"
Name: "{group}\exe Vigil (open panel)"; Filename: "http://127.0.0.1:8787"
Name: "{group}\Uninstall exe Vigil"; Filename: "{uninstallexe}"
Name: "{autodesktop}\exe Vigil"; \
  Filename: "powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\{#Launcher}"""; \
  WorkingDir: "{app}"; IconFilename: "{app}\vigil.ico"; Tasks: desktopicon

[Run]
; Optional loopback-only firewall rule.
Filename: "netsh"; \
  Parameters: "advfirewall firewall add rule name=""exe Vigil (loopback)"" dir=in action=allow protocol=TCP localport=8787 remoteip=127.0.0.1"; \
  Flags: runhidden; Tasks: firewall
; Offer to launch right after install.
Filename: "powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\{#Launcher}"""; \
  WorkingDir: "{app}"; Description: "Launch exe Vigil now"; \
  Flags: postinstall nowait skipifsilent

[UninstallRun]
Filename: "netsh"; Parameters: "advfirewall firewall delete rule name=""exe Vigil (loopback)"""; Flags: runhidden; RunOnceId: "DelFwRule"

[UninstallDelete]
Type: filesandordirs; Name: "{app}\skills"
Type: filesandordirs; Name: "{app}\wordlists"

[Code]
// Warn (do not block) when Docker is not detected: exe Vigil needs it to run tests.
function InitializeSetup(): Boolean;
var
  ResultCode: Integer;
  DockerFound: Boolean;
begin
  DockerFound := Exec('cmd.exe', '/c where docker', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) and (ResultCode = 0);
  if not DockerFound then
    MsgBox('exe Vigil needs Docker Desktop to run penetration tests (workers and the egress '
      + 'proxy run as containers). Docker was not found on this machine.' + #13#10 + #13#10
      + 'You can continue installing now and install Docker Desktop later from '
      + 'https://www.docker.com/products/docker-desktop/ before running a test.',
      mbInformation, MB_OK);
  Result := True;
end;

// Note where user data lives, on first install only.
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    Log('exe Vigil installed. Runtime config and logs live in %LOCALAPPDATA%\exe Vigil.');
end;
