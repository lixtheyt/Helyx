#define AppName        "Helyx"
#define AppPublisher   "lixtheyt"
#define AppUrl         "https://github.com/lixtheyt/Helyx"
#define AppExe         "Helyx.exe"
#define PayloadDir     "publish"
#define AppIcon        "Helyx\helyx.ico"

#define AppGuid        "4B48801E-B4F0-40C9-9465-040E7F4D1542"

#define AppVersion     GetStringFileInfo(PayloadDir + "\" + AppExe, "ProductVersion")

[Setup]
AppId={{{#AppGuid}}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppUrl}
AppSupportURL={#AppUrl}/issues
AppUpdatesURL={#AppUrl}/releases

PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\{#AppName}
DisableProgramGroupPage=yes
DisableDirPage=no
UninstallDisplayName={#AppName}

DisableWelcomePage=no
LicenseFile=LICENSE

AppMutex=Local\Helyx

WizardImageFile=installer-assets\wizard-large.bmp,installer-assets\wizard-large@125.bmp,installer-assets\wizard-large@150.bmp
WizardSmallImageFile=installer-assets\wizard-small.bmp,installer-assets\wizard-small@125.bmp,installer-assets\wizard-small@150.bmp
UninstallDisplayIcon={app}\{#AppExe}
SetupIconFile={#AppIcon}

ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

ChangesEnvironment=yes

OutputDir=installers
OutputBaseFilename=Helyx-{#AppVersion}-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#PayloadDir}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"

[Code]
const
  EnvKey    = 'Environment';
  BackupKey = 'Software\Helyx';

var
  ExistingVersion: string;
  ExistingUninstaller: string;
  GitHubLink: TNewStaticText;

function UninstallKey: string;
begin
  Result := 'Software\Microsoft\Windows\CurrentVersion\Uninstall\' +
            '{' + '{#AppGuid}' + '}_is1';
end;

procedure ReadExistingInstall;
begin
  ExistingVersion := '';
  ExistingUninstaller := '';

  if not RegQueryStringValue(HKEY_CURRENT_USER, UninstallKey, 'DisplayVersion', ExistingVersion) then
    Exit;

  RegQueryStringValue(HKEY_CURRENT_USER, UninstallKey, 'UninstallString', ExistingUninstaller);
end;

function CompareVersions(A: string; B: string): Integer;
var
  PartA, PartB: string;
  Dot: Integer;
begin
  Result := 0;

  while (Result = 0) and ((A <> '') or (B <> '')) do
  begin
    Dot := Pos('.', A);
    if Dot > 0 then
    begin
      PartA := Copy(A, 1, Dot - 1);
      Delete(A, 1, Dot);
    end
    else
    begin
      PartA := A;
      A := '';
    end;

    Dot := Pos('.', B);
    if Dot > 0 then
    begin
      PartB := Copy(B, 1, Dot - 1);
      Delete(B, 1, Dot);
    end
    else
    begin
      PartB := B;
      B := '';
    end;

    if StrToIntDef(PartA, 0) > StrToIntDef(PartB, 0) then
      Result := 1
    else if StrToIntDef(PartA, 0) < StrToIntDef(PartB, 0) then
      Result := -1;
  end;
end;

function RunUninstaller: Boolean;
var
  Code: Integer;
begin
  Result := False;

  if ExistingUninstaller = '' then
    Exit;

  Result := Exec(RemoveQuotes(ExistingUninstaller), '/NORESTART', '',
                 SW_SHOW, ewNoWait, Code);
end;

function AskAboutExisting(Heading: string; Detail: string;
                          KeepCaption: string; KeepHint: string;
                          RemoveCaption: string; RemoveHint: string): Integer;
var
  Form: TSetupForm;
  Title: TNewStaticText;
  Body: TNewStaticText;
  Keep: TNewButton;
  Remove: TNewButton;
  Quit: TNewButton;
  Margin: Integer;
  Gap: Integer;
begin
  Margin := ScaleY(16);
  Gap := ScaleY(10);

  Form := CreateCustomForm(ScaleX(470), ScaleY(240), True, True);
  try
    Form.Caption := 'Helyx Setup';

    Title := TNewStaticText.Create(Form);
    Title.Parent := Form;
    Title.AutoSize := False;
    Title.WordWrap := True;
    Title.Font.Style := [fsBold];
    Title.Font.Size := MulDiv(Title.Font.Size, 11, 9);
    Title.Left := Margin;
    Title.Top := Margin;
    Title.Width := Form.ClientWidth - 2 * Margin;
    Title.Caption := Heading;
    Title.AdjustHeight;

    Body := TNewStaticText.Create(Form);
    Body.Parent := Form;
    Body.AutoSize := False;
    Body.WordWrap := True;
    Body.Left := Margin;
    Body.Top := Title.Top + Title.Height + ScaleY(6);
    Body.Width := Title.Width;
    Body.Caption := Detail;
    Body.AdjustHeight;

    Keep := TNewButton.Create(Form);
    Keep.Parent := Form;
    Keep.Style := bsCommandLink;
    Keep.Caption := KeepCaption;
    Keep.CommandLinkHint := KeepHint;
    Keep.Left := Margin;
    Keep.Top := Body.Top + Body.Height + ScaleY(18);
    Keep.Width := Title.Width;
    Keep.ModalResult := mrYes;
    Keep.Default := True;
    Keep.AdjustHeightIfCommandLink;

    Remove := TNewButton.Create(Form);
    Remove.Parent := Form;
    Remove.Style := bsCommandLink;
    Remove.Caption := RemoveCaption;
    Remove.CommandLinkHint := RemoveHint;
    Remove.Left := Margin;
    Remove.Top := Keep.Top + Keep.Height + Gap;
    Remove.Width := Title.Width;
    Remove.ModalResult := mrNo;
    Remove.AdjustHeightIfCommandLink;

    Quit := TNewButton.Create(Form);
    Quit.Parent := Form;
    Quit.Caption := SetupMessage(msgButtonCancel);
    Quit.Height := ScaleY(23);
    Quit.Width := Form.CalculateButtonWidth([Quit.Caption]);
    Quit.Left := Form.ClientWidth - Margin - Quit.Width;
    Quit.Top := Remove.Top + Remove.Height + Margin;
    Quit.ModalResult := mrCancel;
    Quit.Cancel := True;

    Form.ClientHeight := Quit.Top + Quit.Height + Margin;
    Form.ActiveControl := Keep;

    Result := Form.ShowModal;
  finally
    Form.Free;
  end;
end;

function InitializeSetup: Boolean;
var
  Older: Integer;
  Heading: string;
  Detail: string;
  KeepCaption: string;
  KeepHint: string;
  Answer: Integer;
begin
  Result := True;

  ReadExistingInstall;

  if ExistingVersion = '' then
    Exit;

  if WizardSilent then
    Exit;

  Older := CompareVersions(ExistingVersion, '{#AppVersion}');

  if Older < 0 then
  begin
    Heading := 'Helyx ' + ExistingVersion + ' is already installed';
    Detail := 'This installer carries version {#AppVersion}.';
    KeepCaption := 'Update to {#AppVersion}';
    KeepHint := 'Replaces the copy you have.';
  end
  else if Older > 0 then
  begin
    Heading := 'A newer Helyx is already installed';
    Detail := 'You have ' + ExistingVersion + ', and this installer carries {#AppVersion}.';
    KeepCaption := 'Install {#AppVersion} over it';
    KeepHint := 'This puts the older version back.';
  end
  else
  begin
    Heading := 'Helyx {#AppVersion} is already installed';
    Detail := 'This is the same version you already have.';
    KeepCaption := 'Reinstall {#AppVersion}';
    KeepHint := 'Puts the same files back in place.';
  end;

  Answer := AskAboutExisting(Heading, Detail, KeepCaption, KeepHint,
                             'Remove Helyx from this computer',
                             'Your settings, notes and backups are kept ' +
                             'unless the uninstaller is told otherwise.');

  case Answer of
    mrNo:
      begin
        Result := False;

        if not RunUninstaller then
          MsgBox('Setup could not start the Helyx uninstaller.' + #13#10 +
                 'Remove Helyx from Settings, Apps instead.', mbError, MB_OK);
      end;
    mrCancel:
      Result := False;
  end;
end;

procedure GitHubLinkClick(Sender: TObject);
var
  Code: Integer;
begin
  ShellExec('open', '{#AppUrl}', '', '', SW_SHOW, ewNoWait, Code);
end;

procedure InitializeWizard;
begin
  GitHubLink := TNewStaticText.Create(WizardForm);
  GitHubLink.Parent := WizardForm;
  GitHubLink.Caption := 'GitHub';
  GitHubLink.Cursor := crHand;
  GitHubLink.Font.Color := clBlue;
  GitHubLink.Font.Style := [fsUnderline];
  GitHubLink.OnClick := @GitHubLinkClick;
  GitHubLink.Left := WizardForm.ClientWidth -
                     (WizardForm.CancelButton.Left + WizardForm.CancelButton.Width);
  GitHubLink.Top := WizardForm.CancelButton.Top +
                    (WizardForm.CancelButton.Height - GitHubLink.Height) div 2;
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = wpSelectDir) and (ExistingVersion <> '');
end;

function ReadPath(var Value: string): Boolean;
begin
  Result := RegQueryStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Value);
end;

function PathContains(Existing: string; Dir: string): Boolean;
begin
  Result := Pos(';' + Uppercase(Dir) + ';', ';' + Uppercase(Existing) + ';') > 0;
end;

procedure AddToPath(Dir: string);
var
  Existing: string;
begin
  if not RegValueExists(HKEY_CURRENT_USER, EnvKey, 'Path') then
  begin
    RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Dir);
    Exit;
  end;

  if not ReadPath(Existing) then
  begin
    MsgBox('Helyx could not read your PATH, so it was left untouched.' + #13#10 +
           'Add this folder to it yourself to run helyx from anywhere:' + #13#10#13#10 +
           Dir, mbInformation, MB_OK);
    Exit;
  end;

  if PathContains(Existing, Dir) then
    Exit;

  RegWriteStringValue(HKEY_CURRENT_USER, BackupKey, 'PathBeforeInstall', Existing);

  RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Existing + ';' + Dir);
end;

procedure RemoveFromPath(Dir: string);
var
  Existing: string;
  Updated: string;
  Found: Integer;
  Expected: Integer;
begin
  if not ReadPath(Existing) then
    Exit;

  Found := Pos(';' + Uppercase(Dir) + ';', ';' + Uppercase(Existing) + ';');

  if Found = 0 then
    Exit;

  Updated := Existing;

  if Found = 1 then
    Delete(Updated, 1, Length(Dir) + 1)
  else
    Delete(Updated, Found - 1, Length(Dir) + 1);

  if Uppercase(Existing) = Uppercase(Dir) then
    Expected := 0
  else
    Expected := Length(Existing) - Length(Dir) - 1;

  if Length(Updated) <> Expected then
    Exit;

  RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Updated);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    AddToPath(ExpandConstant('{app}'));
end;

procedure RemoveDataFolder;
var
  Data: string;
begin
  Data := ExpandConstant('{userappdata}\Helyx');

  if not DirExists(Data) then
    Exit;

  if UninstallSilent then
    Exit;

  if MsgBox('Remove the Helyx settings as well?' + #13#10#13#10 +
            'This deletes' + #13#10 + Data + #13#10#13#10 +
            'which holds your project list, your notes, the GitHub token, and ' +
            'every backup and script you made. It cannot be undone.' + #13#10#13#10 +
            'Choose No to keep them for a later install.',
            mbConfirmation, MB_YESNO or MB_DEFBUTTON2) <> IDYES then
    Exit;

  DelTree(Data, True, True, True);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep <> usPostUninstall then
    Exit;

  RemoveFromPath(ExpandConstant('{app}'));
  RemoveDataFolder;

  RegDeleteValue(HKEY_CURRENT_USER, BackupKey, 'PathBeforeInstall');
  RegDeleteKeyIfEmpty(HKEY_CURRENT_USER, BackupKey);
end;
