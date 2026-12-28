; インストーラー（Inno Setup 6）。管理者権限は使わず、使う人のフォルダーに入れる
#define Name "GPM Quick Access"
[Setup]
AppId={{6E0B7A52-3C1D-4C55-9C0E-7B1F6F2A9D31}
AppName={#Name}
AppVersion={#Version}
AppVerName={#Name} {#Version}
AppPublisher=taqwq
VersionInfoVersion={#Version}
DefaultDirName={localappdata}\Programs\GpmQuickAccess
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableWelcomePage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=..\dist
OutputBaseFilename=GpmQuickAccess-{#Version}-setup
SetupIconFile=icon.ico
UninstallDisplayIcon={app}\GpmQuickAccess.exe
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
CloseApplications=no

[Languages]
; 先頭の言語が、どれにも当てはまらない Windows で使われる
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ja"; MessagesFile: "compiler:Languages\Japanese.isl"

[CustomMessages]
ja.Startup=Windows の起動時に自動で起動する
en.Startup=Start with Windows
ja.Launch=GPM Quick Access を起動する
en.Launch=Start GPM Quick Access

[Tasks]
Name: "startup"; Description: "{cm:Startup}"

[Files]
Source: "..\dist\GpmQuickAccess\*"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\{#Name}"; Filename: "{app}\GpmQuickAccess.exe"
Name: "{userstartup}\GpmQuickAccess"; Filename: "{app}\GpmQuickAccess.exe"; WorkingDir: "{app}"; Tasks: startup

[Run]
Filename: "{app}\GpmQuickAccess.exe"; Description: "{cm:Launch}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\GpmQuickAccess.exe"; Parameters: "/exit"; RunOnceId: "Exit"

[UninstallDelete]
Type: files; Name: "{userstartup}\GpmQuickAccess.lnk"
Type: filesandordirs; Name: "{userappdata}\GpmQuickAccess"
Type: files; Name: "{app}\config.ini"
Type: files; Name: "{app}\debug.log"

[Code]
var
  TasksShown: Boolean;

function StartupLink: String;
begin
  Result := ExpandConstant('{userstartup}\GpmQuickAccess.lnk');
end;

{ 動いているものを終わらせてから入れ替える }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
  Old: String;
begin
  Result := '';
  Old := ExpandConstant('{app}\GpmQuickAccess.exe');
  if FileExists(Old) then
    Exec(Old, '/exit', '', SW_HIDE, ewWaitUntilTerminated, Code);
end;

{ 自動起動のチェックを外して入れ直したら、登録も外す }
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and not WizardIsTaskSelected('startup') then
    DeleteFile(StartupLink);
end;

{ 入れ直すときは、いまの自動起動の設定に合わせる。引数で指定されたときと、画面を戻って開き直したときは変えない }
procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID <> wpSelectTasks) or TasksShown then
    Exit;
  TasksShown := True;
  if FileExists(ExpandConstant('{app}\GpmQuickAccess.exe')) and (ExpandConstant('{param:TASKS|-}') = '-') then
    if FileExists(StartupLink) then
      WizardSelectTasks('startup')
    else
      WizardSelectTasks('!startup');
end;
