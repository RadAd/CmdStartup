#define MyAppName "CmdStartup"
#define MyAppVersion "1.2"
#define MyAppPublisher "RadSoft"
#define MyAppGuid "065DFD77-F549-42FD-8B16-BDCE3C367A70"
#define UserCmdStartupFile "%USERPROFILE%\" + MyAppName + ".bat"
#define CmdKey "Software\Microsoft\Command Processor"

[Setup]
; NOTE: The value of AppId uniquely identifies this application. Do not use the same AppId value in installers for other applications.
; (To generate a new GUID, click Tools | Generate GUID inside the IDE.)
AppId={{{#MyAppGuid}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
;AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL=https://github.com/RadAd/CmdStartup
VersionInfoVersion={#MyAppVersion}
DisableWelcomePage=no
DefaultDirName={autopf}\{#MyAppPublisher}\{#MyAppName}
DisableDirPage=yes
DefaultGroupName={#MyAppPublisher}
DisableProgramGroupPage=yes
; Remove the following line to run in administrative install mode (install for all users.)
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputBaseFilename={#MyAppName}Setup
AppModifyPath="{app}\{#MyAppName}Setup.exe" /modify=1
Compression=lzma
SolidCompression=yes
WizardStyle=modern
ArchitecturesInstallIn64BitMode=win64
SetupIconFile={#MyAppName}.ico
UninstallDisplayIcon={app}\{#MyAppName}Setup.exe

[Code]
#ifdef UNICODE
#define AW "W"
#define AWSizeOffset 1
#else
#define AW "A"
#define AWSizeOffset 2
#endif

function ExpandEnvironmentStrings(lpSrc: String; lpDst: String; nSize: DWORD): DWORD;
external 'ExpandEnvironmentStrings{#AW}@kernel32.dll stdcall';

function ExpandEnvVars(const Input: String): String;
var
  Buf: String;
  BufSize: DWORD;
begin
  BufSize := ExpandEnvironmentStrings(Input, #0, 0);
  if BufSize > 0 then
  begin
    SetLength(Buf, BufSize);  // The internal representation is probably +1 (0-termination)
    if ExpandEnvironmentStrings(Input, Buf, BufSize) = 0 then
      RaiseException(Format('Expanding env. strings failed. %s', [SysErrorMessage(DLLGetLastError)]));
    Result := Copy(Buf, 1, BufSize - {#AWSizeOffset});
  end
  else
    RaiseException(Format('Expanding env. strings failed. %s', [SysErrorMessage(DLLGetLastError)]));
end;

var
  Page: TInputFileWizardPage;
  CmdStartupFile: String;

function GetCmdStartupFile(Param: string): String;
begin
  Result := CmdStartupFile;
end;

function GetCmdStartupFileDir(Param: string): String;
begin
  Result := ExpandEnvVars(ExtractFileDir(CmdStartupFile));
end;

function GetCmdStartupFileName(Param: string): String;
begin
  Result := ExpandEnvVars(ExtractFileName(CmdStartupFile));
end;

function AutorunCommand(const ScriptFile: String): String;
begin
  Result := 'if exist "' + ScriptFile + '" call "' + ScriptFile + '"';
end;

function GetAutorunCommand(Param: string): String;
begin
  Result := AutorunCommand(CmdStartupFile);
end;

// The script called by an Autorun value written by this installer, or empty if it is something else
function ScriptFromAutorun(const Value: String): String;
var
  Rest: String;
begin
  Result := '';
  if Pos('if exist "', Value) = 1 then
  begin
    Rest := Copy(Value, Length('if exist "') + 1, Length(Value));
    Rest := Copy(Rest, 1, Pos('"', Rest) - 1);
    if (Rest <> '') and (Value = AutorunCommand(Rest)) then
      Result := Rest;
  end;
end;

// 32-bit cmd.exe has its own machine wide settings on 64-bit Windows
function Use32BitKey: Boolean;
begin
  Result := IsAdminInstallMode and IsWin64;
end;

function GetAutorun(RootKey: Integer): String;
begin
  if not RegQueryStringValue(RootKey, '{#CmdKey}', 'Autorun', Result) then
    Result := '';
end;

function DefaultCmdStartupFile: String;
begin
  Result := ExpandConstant('{param:script}');
  if Result = '' then
    Result := ScriptFromAutorun(GetAutorun(HKA));
  if Result = '' then
    Result := GetPreviousData('ScriptFile', '');
  if Result = '' then
  begin
    // For all users it must be somewhere that only administrators can write to
    if IsAdminInstallMode then
      Result := AddBackslash(WizardDirValue) + '{#MyAppName}.bat'
    else
      Result := '{#UserCmdStartupFile}';
  end;
end;

procedure InitializeWizard;
begin
  Page := CreateInputFilePage(wpWelcome,
    'Select {#MyAppName} Location', 'Where is the {#MyAppName} script located?',
    'Select where the {#MyAppName} script is located, then click Next. It will be created if it does not exist.');

  Page.Add('&Location of the {#MyAppName} script:', 'Batch files (*.bat;*.cmd)|*.bat;*.cmd|All files (*.*)|*.*', '.bat');
  Page.IsSaveButton[0] := True;

  Page.Values[0] := DefaultCmdStartupFile;
end;

procedure RegisterPreviousData(PreviousDataKey: Integer);
begin
  SetPreviousData(PreviousDataKey, 'ScriptFile', CmdStartupFile);
end;

function IsValidScriptFile(const ScriptFile: String): Boolean;
var
  Expanded, Ext: String;
begin
  Expanded := ExpandEnvVars(ScriptFile);
  Ext := Lowercase(ExtractFileExt(Expanded));
  Result := (Pos('"', ScriptFile) = 0)
    and (ExtractFileDrive(Expanded) <> '')
    and ((Ext = '.bat') or (Ext = '.cmd'))
    and not DirExists(Expanded);
end;

function ConfirmReplaceAutorun(RootKey: Integer): Boolean;
var
  Value: String;
begin
  Value := GetAutorun(RootKey);
  Result := (Value = '') or (ScriptFromAutorun(Value) <> '');
  if not Result then
    Result := SuppressibleMsgBox('cmd.exe is already set to run this command when it starts:' + #13#10#13#10
      + Value + #13#10#13#10
      + 'To keep using it, add it to your {#MyAppName} script after installing.' + #13#10#13#10
      + 'Do you want to replace it?', mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = Page.ID then
  begin
    CmdStartupFile := RemoveQuotes(Trim(Page.Values[0]));
    if not IsValidScriptFile(CmdStartupFile) then
    begin
      SuppressibleMsgBox('Enter the full path of a .bat or .cmd file.', mbError, MB_OK, IDOK);
      Result := False;
    end
    else
    begin
      Result := ConfirmReplaceAutorun(HKA);
      if Result and Use32BitKey and (GetAutorun(HKLM32) <> GetAutorun(HKA)) then
        Result := ConfirmReplaceAutorun(HKLM32);
    end;
  end;
end;

// Editing a script shared by all users requires administrator rights
procedure SetShortcutRunAsAdmin(Filename: String);
var
  Stream: TFileStream;
  Buffer: String;
begin
  // A script location with variables, eg %USERPROFILE%, belongs to the user running the shortcut
  if not IsAdminInstallMode or (Pos('%', CmdStartupFile) > 0) then
    Exit;
  Stream := TFileStream.Create(ExpandConstant(Filename), fmOpenReadWrite);
  try
    // SLDF_RUNAS_USER is bit $2000 of the flags at offset 20
    Stream.Seek(21, soFromBeginning);
    SetLength(Buffer, 1);
    Stream.ReadBuffer(Buffer, 1);
    Buffer[1] := Chr(Ord(Buffer[1]) or $20);
    Stream.Seek(-1, soFromCurrent);
    Stream.WriteBuffer(Buffer, 1);
  finally
    Stream.Free;
  end;
end;

var
  KeepAutorun, KeepAutorun32: String;

// Uninstalling always deletes the Autorun value (uninsdeletevalue, also recorded by older versions)
// so if something else has changed it since then put it back afterwards
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ScriptFile: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    // Written by RegisterPreviousData
    if not RegQueryStringValue(HKA, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{{#MyAppGuid}}_is1',
        'Inno Setup CodeFile: ScriptFile', ScriptFile) then
      ScriptFile := '';
    KeepAutorun := GetAutorun(HKA);
    if KeepAutorun = AutorunCommand(ScriptFile) then
      KeepAutorun := '';
    if Use32BitKey then
      KeepAutorun32 := GetAutorun(HKLM32);
    if KeepAutorun32 = AutorunCommand(ScriptFile) then
      KeepAutorun32 := '';
  end
  else if CurUninstallStep = usPostUninstall then
  begin
    if KeepAutorun <> '' then
      RegWriteStringValue(HKA, '{#CmdKey}', 'Autorun', KeepAutorun);
    if KeepAutorun32 <> '' then
      RegWriteStringValue(HKLM32, '{#CmdKey}', 'Autorun', KeepAutorun32);
  end;
end;

procedure AddToReadyMemo(var Memo: string; Info, NewLine: string);
begin
  if Info <> '' then
    Memo := Memo + Info + Newline + NewLine;
end;

function UpdateReadyMemo(
  Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo, MemoComponentsInfo,
  MemoGroupInfo, MemoTasksInfo: String): String;
begin
  if IsAdminInstallMode() then
    Result := Result + 'Install for all users' + Newline + NewLine
  else
    Result := Result + 'Install for current user only' + Newline + NewLine;

  Result := Result + '{#MyAppName} script:' + Newline;
  Result := Result + Space + CmdStartupFile + Newline + NewLine;

  AddToReadyMemo(Result, MemoUserInfoInfo, NewLine);
  AddToReadyMemo(Result, MemoDirInfo, NewLine);
  AddToReadyMemo(Result, MemoTypeInfo, NewLine);
  AddToReadyMemo(Result, MemoComponentsInfo, NewLine);
  AddToReadyMemo(Result, MemoGroupInfo, NewLine);
  AddToReadyMemo(Result, MemoTasksInfo, NewLine);
end;

[CustomMessages]
NameAndVersion=%1 v%2

[Files]
Source: "{srcexe}"; DestDir: "{app}"; DestName: "{#MyAppName}Setup.exe"; Flags: external
Source: "CmdStartup.bat"; DestDir: "{code:GetCmdStartupFileDir}"; DestName: "{code:GetCmdStartupFileName}"; Flags: onlyifdoesntexist uninsneveruninstall

[Registry]
Root: HKA; Subkey: "{#CmdKey}"; ValueType: string; ValueName: "Autorun"; ValueData: "{code:GetAutorunCommand}"; Flags: uninsdeletevalue
Root: HKLM32; Subkey: "{#CmdKey}"; ValueType: string; ValueName: "Autorun"; ValueData: "{code:GetAutorunCommand}"; Flags: uninsdeletevalue; Check: Use32BitKey

[Icons]
Name: "{group}\Edit {#MyAppName}"; Filename: "Notepad.exe"; Parameters: """{code:GetCmdStartupFile}"""; AfterInstall: SetShortcutRunAsAdmin('{group}\Edit {#MyAppName}.lnk')

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

