#define MyAppName "ZEROward Local"
#define MyAppVersion "0.1.0"

[Setup]
AppId={{6495E80E-A0C9-4CDF-B8F9-027BD48138BA}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher=ZEROward
DefaultDirName={localappdata}\Programs\ZEROward Local
DefaultGroupName=ZEROward Local
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible and not arm64
ArchitecturesInstallIn64BitMode=x64compatible and not arm64
MinVersion=10.0
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
OutputDir=output\local
OutputBaseFilename=ZEROward-Local-Setup
UninstallDisplayName=ZEROward Local
DisableProgramGroupPage=no
CloseApplications=no
RestartApplications=no

[Languages]
Name: "korean"; MessagesFile: "compiler:Languages\Korean.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "바탕화면 바로가기 만들기"; GroupDescription: "추가 바로가기"; Flags: unchecked

[Files]
Source: "build\local-stage\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\ZEROward Local"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\Launch-LocalEdition.ps1"""; WorkingDir: "{app}"
Name: "{group}\ZEROward Local 종료"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\Stop-LocalEdition.ps1"""; WorkingDir: "{app}"
Name: "{autodesktop}\ZEROward Local"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\Launch-LocalEdition.ps1"""; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\Launch-LocalEdition.ps1"""; Description: "ZEROward Local 실행"; Flags: nowait postinstall skipifsilent runhidden

[UninstallRun]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\Stop-LocalEdition.ps1"""; Flags: runhidden; RunOnceId: "StopZeroLocal"

[UninstallDelete]
Type: files; Name: "{localappdata}\ZEROwardLocal\server-out.log"
Type: files; Name: "{localappdata}\ZEROwardLocal\server-error.log"
Type: files; Name: "{localappdata}\ZEROwardLocal\server-process.json"
Type: dirifempty; Name: "{localappdata}\ZEROwardLocal"

[Code]
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  StopScript: String;
  ResultCode: Integer;
begin
  Result := '';
  StopScript := ExpandConstant('{app}\Stop-LocalEdition.ps1');
  if FileExists(StopScript) then
  begin
    if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
      '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + StopScript + '"',
      '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      Result := 'Could not stop the installed ZEROward Local server.'
    else if ResultCode <> 0 then
      Result := 'Please stop ZEROward Local before updating.';
  end;
end;
