; Innosetup 6

#define DirDataName "RMovieDatabase"

[Setup]
AppName=RMovieDatabase
AppVerName=RMovieDatabase 1.3.34.0
AppPublisher=RMovieDatabase
AppVersion=1.3.34.0
AppId=RMovieDatabase

DefaultDirName={pf}\RMovieDatabase
DefaultGroupName=RMovieDatabase

LicenseFile=license.txt
InfoBeforeFile=readme.txt

SetupIconFile=..\res\icons\rmoviedatabase.ico
OutputBaseFilename=RMovieDatabase_install
ChangesAssociations=true
UninstallDisplayName=RMovieDatabase
AllowNoIcons=true
WizardStyle=modern

Compression=lzma
SolidCompression=yes

[Code]
var
  DataDir: String;
  DocsDir: String;
  UseDataDir: Boolean;
  AppVirtualDir: String;
  DirsReady: Boolean;

const
  DarkBg      = $2D2D2D; // main window/page background
  DarkBgAlt   = $1E1E1E; // recessed areas (license/memo boxes)
  DarkText    = $E6E6E6;
  DarkAccent  = $FF9933; // TColor is $BBGGRR - this is RGB(0x33,0x99,0xFF), the app's own accent blue

function SetWindowTheme(hWnd: LongWord; pszSubAppName, pszSubIdList: WideString): LongWord;
  external 'SetWindowTheme@uxtheme.dll stdcall';

procedure DarkenControl(C: TControl);
begin
  if C is TNewEdit then
  begin
    TNewEdit(C).Color := DarkBgAlt;
    TNewEdit(C).Font.Color := DarkText;
  end
  else if C is TPasswordEdit then
  begin
    TPasswordEdit(C).Color := DarkBgAlt;
    TPasswordEdit(C).Font.Color := DarkText;
  end
  else if C is TNewCheckListBox then
  begin
    TNewCheckListBox(C).Color := DarkBgAlt;
    TNewCheckListBox(C).Font.Color := DarkText;
  end
  else if C is TListBox then
  begin
    TListBox(C).Color := DarkBgAlt;
    TListBox(C).Font.Color := DarkText;
  end
  else if C is TRichEditViewer then
  begin
    TRichEditViewer(C).Color := DarkBgAlt;
    TRichEditViewer(C).Font.Color := DarkText;
  end
  else if C is TNewMemo then
  begin
    TNewMemo(C).Color := DarkBgAlt;
    TNewMemo(C).Font.Color := DarkText;
  end
  else if C is TNewComboBox then
  begin
    TNewComboBox(C).Color := DarkBgAlt;
    TNewComboBox(C).Font.Color := DarkText;
  end
  else if C is TPanel then
  begin
    TPanel(C).Color := DarkBg;
    TPanel(C).Font.Color := DarkText;
  end
  else if C is TNewNotebookPage then
    TNewNotebookPage(C).Color := DarkBg
  else if C is TNewStaticText then
    TNewStaticText(C).Font.Color := DarkText
  else if C is TLabel then
    TLabel(C).Font.Color := DarkText
  else if C is TNewRadioButton then
  begin
    { Like the app's own native ListView/TreeView bug, this button's label
      is drawn via the OS visual style (DrawThemeText), which ignores
      Font.Color entirely - e.g. the License Agreement page's "I accept" /
      "I do not accept" text stayed dark-on-dark despite this. Stripping the
      theme from the control's own handle drops it back to plain GDI text
      drawing, which does respect Font.Color. }
    TNewRadioButton(C).Font.Color := DarkText;
    SetWindowTheme(TNewRadioButton(C).Handle, '', '');
  end
  else if C is TNewCheckBox then
  begin
    TNewCheckBox(C).Font.Color := DarkText;
    SetWindowTheme(TNewCheckBox(C).Handle, '', '');
  end;
  // TNewButton left alone on purpose - buttons stay their default white/system look
end;

procedure DarkenRecursive(C: TWinControl);
var
  i: Integer;
begin
  DarkenControl(C);
  for i := 0 to C.ControlCount - 1 do
  begin
    DarkenControl(C.Controls[i]);
    if C.Controls[i] is TWinControl then
      DarkenRecursive(TWinControl(C.Controls[i]));
  end;
end;

procedure ApplyDarkTheme;
var
  i: Integer;
begin
  WizardForm.Color := DarkBg;
  WizardForm.MainPanel.Color := DarkBg;
  WizardForm.PageNameLabel.Font.Color := DarkText;
  WizardForm.PageDescriptionLabel.Font.Color := DarkText;
  WizardForm.WelcomeLabel1.Font.Color := DarkText;
  WizardForm.WelcomeLabel2.Font.Color := DarkText;
  WizardForm.FinishedLabel.Font.Color := DarkText;
  WizardForm.FinishedHeadingLabel.Font.Color := DarkText;

  for i := 0 to WizardForm.OuterNotebook.PageCount - 1 do
    TNewNotebookPage(WizardForm.OuterNotebook.Pages[i]).Color := DarkBg;
  for i := 0 to WizardForm.InnerNotebook.PageCount - 1 do
    TNewNotebookPage(WizardForm.InnerNotebook.Pages[i]).Color := DarkBg;

  DarkenRecursive(WizardForm.InnerPage);
  DarkenRecursive(WizardForm.OuterNotebook);
  DarkenRecursive(WizardForm.InnerNotebook);

  { TRichEditViewer (LicenseMemo/InfoBeforeMemo/InfoAfterMemo) loads its
    content as RTF, which carries its own per-run text color baked in at
    load time - the generic DarkenControl pass above sets the control's
    ambient Font.Color, which a RichEdit only applies to text typed AFTER
    that point, not to what's already loaded, so the license/readme text
    stayed dark-on-dark. UseRichEdit=False drops it back to a plain-text
    control, which always renders every character in the control's own
    Color/Font - fine here since these are plain .txt files with no real
    RTF formatting to lose. }
  WizardForm.LicenseMemo.UseRichEdit := False;
  WizardForm.LicenseMemo.Font.Color := DarkText;
  WizardForm.LicenseMemo.Color := DarkBgAlt;
  WizardForm.InfoBeforeMemo.UseRichEdit := False;
  WizardForm.InfoBeforeMemo.Font.Color := DarkText;
  WizardForm.InfoBeforeMemo.Color := DarkBgAlt;
  WizardForm.InfoAfterMemo.UseRichEdit := False;
  WizardForm.InfoAfterMemo.Font.Color := DarkText;
  WizardForm.InfoAfterMemo.Color := DarkBgAlt;
end;

procedure InitializeWizard();
begin
  ApplyDarkTheme;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  ApplyDarkTheme;
end;

// Computed lazily, not only from NextButtonClick: Inno skips the "Select
// Destination" page on an upgrade over an existing install and on silent
// installs, so NextButtonClick(wpSelectDir) never ran, DataDir stayed empty and
// "{code:GetDataDir}\Scripts" resolved to "\Scripts" - the root of C:\ - instead
// of {commonappdata}\RMovieDatabase\Scripts.
procedure EnsureDataDirs;
var
  Ver: Cardinal;
  VerMajor: Cardinal;
  s: string;
begin
  if DirsReady then
    Exit;
  Ver := GetWindowsVersion();
  VerMajor := Ver shr 24;
  UseDataDir := (VerMajor >= 5) and (not (FileExists(ExpandConstant('{app}') + '\default.xml') or FileExists(ExpandConstant('{app}') + '\prefs.xml')));
  if UseDataDir then
  begin
    DataDir := ExpandConstant('{commonappdata}') + '\' + ExpandConstant('{#DirDataName}');
    DocsDir := ExpandConstant('{userdocs}');
  end
  else
  begin
    DataDir := ExpandConstant('{app}');
    DocsDir := ExpandConstant('{app}');
  end;
  s := ExpandConstant('{app}');
  s := ExtractRelativePath(ExtractFileDrive(s), s);
  AppVirtualDir := ExpandConstant('{localappdata}') + '\VirtualStore\' + s;
  DirsReady := True;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = wpSelectDir then
  begin
    // The destination may have changed: recompute.
    DirsReady := False;
    EnsureDataDirs;
  end;
end;

function GetUseDataDir: Boolean;
begin
  EnsureDataDirs;
  Result := UseDataDir;
end;

function GetDataDir(Default: String): String;
begin
  EnsureDataDirs;
  Result := DataDir;
end;

function GetDocsDir(Default: String): String;
begin
  EnsureDataDirs;
  Result := DocsDir;
end;

function GetAppVirtualDir(Default: String): String;
begin
  EnsureDataDirs;
  Result := AppVirtualDir;
end;

[Dirs]
Name: "{commonappdata}\{#DirDataName}"; Permissions: users-modify; Check: GetUseDataDir

[Files]
Source: "RMovieDatabase.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "AMCReport.exe"; DestDir: "{app}"; Flags: ignoreversion; Components: PrintTemplates
Source: "AMCExchange.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "MediaInfo.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "libeay32.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "ssleay32.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "license.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "readme.txt"; DestDir: "{app}"; Flags: ignoreversion

Source: "Toolbars\*.bmp"; DestDir: "{app}\Toolbars"; Flags: ignoreversion
Source: "Languages\*.*"; Excludes: "English.*"; DestDir: "{app}\Languages"; Flags: ignoreversion; Components: Lang
Source: "Languages\English.*"; DestDir: "{app}\Languages"; Flags: ignoreversion
Source: "FRUSER.CNT"; DestDir: "{app}"; Flags: ignoreversion; Components: PrintTemplates
Source: "FRUSER.HLP"; DestDir: "{app}"; Flags: ignoreversion; Components: PrintTemplates

Source: "default.xml"; DestDir: "{code:GetDataDir}"; Flags: onlyifdoesntexist
Source: "Codecs.ini"; DestDir: "{code:GetDataDir}"; Flags: onlyifdoesntexist

Source: "Templates\*.gif"; DestDir: "{code:GetDataDir}\Templates"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\*.png"; DestDir: "{code:GetDataDir}\Templates"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\*.htm*"; DestDir: "{code:GetDataDir}\Templates"; Flags: onlyifdoesntexist; Components: HtmlTemplates
Source: "Templates\*.txt"; DestDir: "{code:GetDataDir}\Templates"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\*.zip"; DestDir: "{code:GetDataDir}\Templates"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\dvd_fr_light\*.*"; DestDir: "{code:GetDataDir}\Templates\dvd_fr_light"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\Indigo\*.*"; DestDir: "{code:GetDataDir}\Templates\Indigo"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\RedLine\*.*"; DestDir: "{code:GetDataDir}\Templates\RedLine"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\BlueBasic\*.*"; DestDir: "{code:GetDataDir}\Templates\BlueBasic"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\Rainbow Seagull\*.*"; DestDir: "{code:GetDataDir}\Templates\Rainbow Seagull"; Flags: ignoreversion; Components: HtmlTemplates
Source: "Templates\Haseo\*.*"; DestDir: "{code:GetDataDir}\Templates\Haseo"; Flags: ignoreversion recursesubdirs; Components: HtmlTemplates
Source: "Templates\*.frf"; DestDir: "{code:GetDataDir}\Templates"; Flags: onlyifdoesntexist; Components: PrintTemplates

Source: "Scripts\*.*"; DestDir: "{code:GetDataDir}\Scripts"; Flags: ignoreversion; Components: Scripts

[Registry]
Root: HKCR; Subkey: .amc; ValueType: string; ValueData: RMovieDatabase; Flags: uninsdeletekey
Root: HKCR; Subkey: RMovieDatabase; ValueType: string; ValueData: RMovieDatabase; Flags: uninsdeletekey
Root: HKCR; Subkey: RMovieDatabase\Shell\Open\Command; ValueType: string; ValueData: """{app}\RMovieDatabase.exe"" ""%1"""; Flags: uninsdeletevalue
Root: HKCR; Subkey: RMovieDatabase\DefaultIcon; ValueType: string; ValueData: {app}\RMovieDatabase.exe,1; Flags: uninsdeletevalue

[Icons]
Name: "{group}\RMovieDatabase"; Filename: "{app}\RMovieDatabase.exe"; WorkingDir: "{app}"
Name: "{group}\Report Designer"; Filename: "{app}\amcreport.exe"; Parameters: """{code:GetDataDir}\AMCReport.ini"""; WorkingDir: "{app}"; Flags: createonlyiffileexists
Name: "{app}\Link to data files (prefs, scripts, templates)"; FileName: "{code:GetDataDir}"; Check: GetUseDataDir

[InstallDelete]
Type: files; Name: "{app}\Toolbars\Classic.bmp"
Type: files; Name: "{app}\Toolbars\Kids.bmp"
Type: files; Name: "{code:GetAppVirtualDir}\prefs.xml"; Check: GetUseDataDir; MinVersion: 0,6.0
Type: files; Name: "{code:GetAppVirtualDir}\default.xml"; Check: GetUseDataDir; MinVersion: 0,6.0

[UninstallDelete]
Type: dirifempty; Name: "{app}\Languages"
Type: dirifempty; Name: "{app}\Toolbars"
Type: dirifempty; Name: "{code:GetDataDir}\Templates"
Type: dirifempty; Name: "{code:GetDataDir}\Scripts"
Type: dirifempty; Name: "{code:GetDocsDir}\Catalogs"
Type: files; Name: "{code:GetDataDir}\prefs.xml"
Type: files; Name: "{code:GetDataDir}\scripts.ini"
Type: files; Name: "{code:GetDataDir}\AMCReport.ini"
Type: files; Name: "{code:GetDataDir}\scan.log"
Type: files; Name: "{app}\AMCReport.ini"
Type: files; Name: "{app}\FRUSER.GID"
Type: dirifempty; Name: "{code:GetDataDir}"; Check: GetUseDataDir
Type: dirifempty; Name: "{app}"

[Components]
Name: Lang; Description: Language files (translations); Types: custom full
Name: Scripts; Description: Scripts; Types: custom full
Name: PrintTemplates; Description: Printing templates & report designer; Types: custom full
Name: HtmlTemplates; Description: HTML export templates; Types: custom full
