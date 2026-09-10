unit functions_files;

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  Classes, Windows, SysUtils, Graphics, DateUtils, CommDlg,
  {$IFDEF ANTUNICODE}
  TntSysUtils,
  {$ENDIF}
  Controls;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  TFileSizeUnit = (fsuB, fsuKB, fsuMB, fsuGB);
  {$IFDEF ANTUNICODE}
  TAntFileName = TWideFileName;
  {$ELSE}
  TAntFileName = TFileName;
  {$ENDIF}

var
  strHelpFile: TAntFileName;

procedure CopyAllFiles(const strSourceMask: string; const strDestFolder: string);
function CopyWithoutOverwrite(const strSourceFile, strDestPath: string): string;
procedure LaunchHelp(const Sender: TControl); overload;
procedure LaunchHelp(const HelpContext: Integer); overload;
// Both the WideString and the string (ANSI) overloads always compile here
// (not gated behind ANTUNICODE, unlike the rest of this ifdef block) so a
// caller with a real wide path - e.g. one containing a character outside
// the ANSI codepage - can launch/reveal it correctly via ShellExecuteW.
procedure LaunchProg(const CommandLine: WideString); overload;
procedure LaunchProg(const CommandLine, Folder: WideString); overload;
procedure LaunchProg(const CommandLine, Params, Folder: WideString); overload;
procedure LaunchExplorer(const FileName: WideString); overload;
procedure LaunchProg(const CommandLine: string); overload;
procedure LaunchProg(const CommandLine, Folder: string); overload;
procedure LaunchProg(const CommandLine, Params, Folder: string); overload;
procedure LaunchExplorer(const FileName: string); overload;
procedure DumpToFile(const FileName, Value: string);
procedure LogToFile(const FileName, Value: string);
function ValidateFileName(const AFileName: string): string;
procedure ExtractFileSize(const strFileName: string; MakeString: Boolean; var FileSize: string; var NumberOfFiles: Integer; SizeUnit: TFileSizeUnit);
function GetFileSizeUnitId(SizeUnit: TFileSizeUnit): Integer;
function SumSizeStr(const A, B: string; SizeUnit: TFileSizeUnit): string;
function Deltree(sDir: string): Boolean;
function GetBuild3(const AFileName: TAntFileName): string;
function GetBuild4(const AFileName: TAntFileName): string;
function GetFileSize(const FileName: TAntFileName): Int64;
function GetShellIcon(csidl: Integer; const Large: Boolean): TIcon;
function GetVolumeLabel(const DriveLetter: Char): string;
{$IFDEF ANTUNICODE}
function MakeUniqueFileName(const strFileName: WideString; const Separator: WideString = ''): WideString;
function GetIcon(const FileName: WideString; const Large: Boolean): TIcon;
function GetShellPath(csidl: Integer): WideString;
function GetShellCaption(csidl: Integer): WideString;
function GetDirectoryIcon(const Folder: WideString; const Large: Boolean): TIcon;
function GetFileDates(const FileName: WideString; out Created, Modified, Access: TDateTime): Boolean;
function GetFileModifiedDate(const FileName: WideString): TDateTime;
function FileOrDirExists(const FileName: WideString): Boolean;
function WideSetCurrentDir(const FileName: WideString): Boolean;
function ResolveLink(const widepath: WideString): WideString;
{$ELSE}
function MakeUniqueFileName(const strFileName: string; const Separator: string = ''): string;
function GetIcon(const FileName: string; const Large: Boolean): TIcon;
function GetShellPath(csidl: Integer): string;
function GetShellCaption(csidl: Integer): string;
function GetDirectoryIcon(const Folder: string; const Large: Boolean): TIcon;
function GetFileDates(const FileName: string; out Created, Modified, Access: TDateTime): Boolean;
function GetFileModifiedDate(const FileName: string): TDateTime;
function FileOrDirExists(const FileName: string): Boolean;
function ResolveLink(const Path: string): string;
{$ENDIF}
function CountFolderContents(const Folder: TAntFileName; const CountFolders, CountFiles, Recursive: Boolean): Integer;
function DirectoryIsEmpty(Directory: string): Boolean;
function ListDirectory(const ADir: TFileName; const AMask: string): string;
function DeleteFolder(ADirName: string; OnlyIfEmpty: Boolean): boolean;
function CopyFolder(ASourceDir, ATargetDir: string): boolean;
function GetRealPictureExt(AStream: TStream; const IfPNG, IfJPG, IfGIF, IfBMP, Current: string): string;
function IsSameFileSize(const File1, File2: TFileName): Boolean;
function IsSameFileAttr(const File1, File2: TFileName; const Allow1hDiff: Boolean = False; const Epsilon: Extended = OneSecond): Boolean;
function IsSameFileDate(const File1, File2: TFileName; const Allow1hDiff: Boolean = False; const Epsilon: Extended = OneSecond): Boolean;
function IsValidMultibyteUtf8(const S: string): Boolean;
function StoreablePathFromWide(const WidePath: WideString): string;
function WidenStoredPath(const S: string): WideString;
function MakeAnsiDisplayText(const WideText: WideString): string;
function WFileExists(const S: string): Boolean;
function WGetFileSize64(const S: string; out Size: Int64): Boolean;
function SelectFilesUnicodeSafe(OwnerWnd: HWND; const Filter, InitialDir, Title: string;
  AllowMultiSelect: Boolean; FileNames: TStrings): Boolean;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

uses
  Math, StrUtils,
  ShlObj, ActiveX, ShellAPI, functions_sys, functions_str, ComObj;

{$IFDEF ANTUNICODE}
// bug in ShellAPI
function SHGetFileInfoW2(pszPath: PWideChar; dwFileAttributes: DWORD; var psfi: TSHFileInfoW; cbFileInfo, uFlags: UINT): DWORD; stdcall; external 'shell32.dll' name 'SHGetFileInfoW';
{$ENDIF}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure CopyAllFiles(const strSourceMask: string; const strDestFolder: string);
var
  SearchInfo: TSearchRec;
  FileFound: integer;
begin
  FileFound := FindFirst(strSourceMask, faAnyFile, SearchInfo);
  while FileFound = 0 do
  begin
    CopyFile(PChar(ExtractFilePath(strSourceMask)+'\'+SearchInfo.Name), PChar(strDestFolder+'\'+ExtractFileName(SearchInfo.Name)), false);
    FileFound := FindNext(SearchInfo);
  end;
  FindClose(SearchInfo);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function CopyWithoutOverwrite(const strSourceFile, strDestPath: string): string;
var
  strDestFile: string;
begin
  strDestFile := MakeUniqueFileName(strDestPath + ExtractFileName(strSourceFile));
  if CopyFile(PChar(strSourceFile), PChar(strDestFile), True) then
    Result := ExtractFileName(strDestFile)
  else
    Result := '';
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function MakeUniqueFileName(const strFileName: WideString; const Separator: WideString): WideString;
begin
  if FileOrDirExists(strFileName) then
    repeat
      Sleep(Random(24)+1);
      Result := WideFormat('%s%s%d%s', [WideChangeFileExt(strFileName, ''), Separator, GetTickCount, WideExtractFileExt(strFileName)]);
    until not FileOrDirExists(Result)
  else
    Result := strFileName;
end;
{$ELSE}
function MakeUniqueFileName(const strFileName: string; const Separator: string): string;
begin
  Result := strFileName;
  while FileOrDirExists(Result) do
  begin
    Sleep(Random(24)+1);
    Result := Format('%s%s%d%s', [ChangeFileExt(strFileName, ''), Separator, GetTickCount, ExtractFileExt(strFileName)]);
  end;
end;
{$ENDIF}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure LaunchHelp(const Sender: TControl);
begin
  LaunchHelp(Sender.HelpContext);
end;

procedure LaunchHelp(const HelpContext: Integer);
var
  f: TAntFileName;
begin
  {$IFDEF ANTUNICODE}
  f := WideExtractShortPathName(strHelpFile); // hh.exe seems unable to open a file with unicode path
  if f = '' then
  {$ENDIF}
    f := strHelpFile;
  LaunchProg( 'hh.exe', Format('-mapid %d ', [HelpContext]) + f, '');
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure LaunchProg(const CommandLine: WideString);
begin
  if IsWindowsNT then
    ShellExecuteW(0, nil, PWideChar(CommandLine), nil, nil, SW_NORMAL)
  else
    ShellExecute(0, nil, PChar(AnsiString(CommandLine)), nil, nil, SW_NORMAL);
end;

procedure LaunchProg(const CommandLine, Folder: WideString);
begin
  if IsWindowsNT then
    ShellExecuteW(0, nil, PWideChar(CommandLine), nil, PWideChar(Folder), SW_NORMAL)
  else
    ShellExecute(0, nil, PChar(AnsiString(CommandLine)), nil, PChar(AnsiString(Folder)), SW_NORMAL);
end;

procedure LaunchProg(const CommandLine, Params, Folder: WideString); overload;
begin
  if IsWindowsNT then
    ShellExecuteW(0, nil, PWideChar(CommandLine), PWideChar(Params), PWideChar(Folder), SW_NORMAL)
  else
    ShellExecute(0, nil, PChar(AnsiString(CommandLine)), PChar(AnsiString(Params)), PChar(AnsiString(Folder)), SW_NORMAL);
end;

procedure LaunchExplorer(const FileName: WideString); overload;
begin
  if IsWindowsNT then
    ShellExecuteW(0, nil, PWideChar(WideString('explorer.exe')), PWideChar(WideString('/select, "' + FileName + '"')), nil, SW_NORMAL)
  else
    ShellExecute(0, nil, PChar(AnsiString('explorer.exe')), PChar(AnsiString('/select, "' + FileName + '"')), nil, SW_NORMAL);
end;

procedure LaunchProg(const CommandLine: string);
begin
  ShellExecute(0, nil, PChar(CommandLine), nil, nil, SW_NORMAL);
end;

procedure LaunchProg(const CommandLine, Folder: string);
begin
  ShellExecute(0, nil, PChar(CommandLine), nil, PChar(Folder), SW_NORMAL);
end;

procedure LaunchProg(const CommandLine, Params, Folder: string); overload;
begin
  ShellExecute(0, nil, PChar(CommandLine), PChar(Params), PChar(Folder), SW_NORMAL);
end;

procedure LaunchExplorer(const FileName: string); overload;
begin
  ShellExecute(0, nil, PChar('explorer.exe'), PChar('/select, "' + FileName + '"'), nil, SW_NORMAL);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure DumpToFile(const FileName, Value: string);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(FileName, fmCreate);
  try
    fs.Size := 0;
    fs.WriteBuffer(Value[1], Length(Value));
  finally
    fs.Free;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure LogToFile(const FileName, Value: string);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(FileName, fmOpenReadWrite);
  try
    fs.Seek(fs.Size, soFromBeginning);
    fs.WriteBuffer(sLinebreak[1], Length(sLinebreak));
    fs.WriteBuffer(Value[1], Length(Value))
  finally
    fs.Free;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function ValidateFileName(const AFileName: string): string;
var
  i: Integer;
begin
  if AFileName <> '' then
  begin
    Result := AFileName;
    for i := 1 to Length(Result) do
      case Result[i] of
        '"' :
          Result[i] := '''';
        '?' :
          Result[i] := '.';
        '\', ':', '/', '*', '<', '>', '|' :
          Result[i] := '-';
      end;
  end else
  begin
    Sleep(50);
    Result := IntToStr(GetTickCount);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  PFixedFileInfo = ^TFixedFileInfo;
  TFixedFileInfo = record
     Signature: DWord;
     StrucVersion: DWord;
     Minor: Word;
     Major: Word;
     Build: Word;
     Release: Word;
     FileFlagsMask: DWord;
     FileFlags: DWord;
     FileOS: DWord;
     FileType: DWord;
     FileSubtype: DWord;
     FileDateMS: DWord;
     FileDateLS: DWord;
  end;

function GetFileInfo(const AFileName: TAntFileName): TFixedFileInfo;
var
  Handle, VersionSize: DWORD;
  SubBlock: string;
  Temp: Pointer;
  Data: Pointer;
  ok: Boolean;
begin
  SubBlock := '\';
  {$IFDEF ANTUNICODE}
  if IsWindowsNT then
    VersionSize := GetFileVersionInfoSizeW(PWideChar(AFileName), Handle)
  else
  {$ENDIF}
    VersionSize := GetFileVersionInfoSize(PChar(AnsiString(AFileName)), Handle);
  if VersionSize > 0 then
  begin
    GetMem(Temp, VersionSize);
    try
      {$IFDEF ANTUNICODE}
      if IsWindowsNT then
        ok := GetFileVersionInfoW(PWideChar(AFileName), Handle, VersionSize, Temp)
      else
      {$ENDIF}
        ok := GetFileVersionInfo(PChar(AnsiString(AFileName)), Handle, VersionSize, Temp);
      if ok and VerQueryValue(Temp, PChar(SubBlock), Data, VersionSize) then
        Result := PFixedFileInfo(Data)^;
    finally
      FreeMem(Temp);
    end;
  end else
    RaiseLastOSError;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function GetBuild3(const AFileName: TAntFileName): string;
begin
  with GetFileInfo(AFileName) do
    Result := Format('%d.%d%d.%d', [Major, Minor, Release, Build]);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function GetBuild4(const AFileName: TAntFileName): string;
begin
  with GetFileInfo(AFileName) do
    Result := Format('%d.%d.%d.%d', [Major, Minor, Release, Build]);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure ExtractFileSize(const strFileName: string; MakeString: Boolean; var FileSize: string; var NumberOfFiles: Integer; SizeUnit: TFileSizeUnit);
var
  iSize: Int64;
  NewValue: string;
  SearchRec: TSearchRec;
  Found: Boolean;
begin
  Found := FindFirst(strFileName, faAnyFile, SearchRec) = 0;
  if Found then
  begin
    iSize := (Int64(SearchRec.FindData.nFileSizeHigh) shl 32) + SearchRec.FindData.nFileSizeLow;
    FindClose(SearchRec);
  end
  else
    // The plain ANSI FindFirst above can't find a file whose real path
    // isn't representable as ANSI text (see WidenStoredPath) - try the
    // wide-aware lookup before giving up.
    Found := WGetFileSize64(strFileName, iSize);
  if Found then
  begin
    if SizeUnit = fsuGB then
      // Kept as a decimal value (unlike B/KB/MB) since a whole-number GB count
      // is too coarse to be useful - most single movie files are a few GB.
      NewValue := FormatFloat('0.00', iSize / (1024.0 * 1024.0 * 1024.0))
    else
    begin
      if SizeUnit > fsuMB then
        iSize := iSize div 1024;
      if SizeUnit > fsuKB then
        iSize := iSize div 1024;
      if SizeUnit > fsuB then
        iSize := iSize div 1024;
      NewValue := IntToStr(iSize);
    end;
    if FileSize = '' then
    begin
      FileSize := NewValue;
    end else
    begin
      if makeString then
        FileSize := Format('%s+%s', [FileSize, NewValue])
      else
        try
          FileSize := SumSizeStr(FileSize, NewValue, SizeUnit);
        except
        end;
    end;
    Inc(NumberOfFiles);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function GetFileSizeUnitId(SizeUnit: TFileSizeUnit): Integer;
begin
  Result := -1;
  case SizeUnit of
    fsuB: Result := 0;
    fsuKB: Result := 1;
    fsuMB: Result := 2;
    fsuGB: Result := 3;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

// A GB-unit size string is decimal (e.g. "4.70"), so summing multiple files'
// sizes (multi-disc movies) needs float parsing/formatting - plain
// StrToInt64Def would silently read it as 0 and drop that disk's size.
function SumSizeStr(const A, B: string; SizeUnit: TFileSizeUnit): string;
begin
  if SizeUnit = fsuGB then
    Result := FormatFloat('0.00', StrToFloatDef(A, 0) + StrToFloatDef(B, 0))
  else
    Result := IntToStr(StrToInt64Def(A, 0) + StrToInt64Def(B, 0));
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function Deltree(sDir: string): Boolean;
var
  iIndex: Integer;
  SearchRec: TSearchRec;
  sFileName: string;
begin
  sDir := sDir + '\*.*';
  iIndex := FindFirst(sDir, faAnyFile, SearchRec);
  while iIndex = 0 do
  begin
    sFileName := ExtractFileDir(sDir) + '\' + SearchRec.Name;
    if SearchRec.Attr = faDirectory then
    begin
    if (SearchRec.Name <> '' ) and
       (SearchRec.Name <> '.') and
       (SearchRec.Name <> '..') then
       Deltree(sFileName);
    end else
    begin
      if SearchRec.Attr <> 0 then
        FileSetAttr(sFileName, 0);
      DeleteFile(sFileName);
    end;
    iIndex := FindNext(SearchRec);
  end;
  FindClose(SearchRec);
  RemoveDir(ExtractFileDir(sDir));
  Result := True;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}


{$IFDEF ANTUNICODE}
function GetIcon(const FileName: WideString; const Large: Boolean): TIcon;
{$ELSE}
function GetIcon(const FileName: string; const Large: Boolean): TIcon;
{$ENDIF}
var
  {$IFDEF ANTUNICODE}
  sfiW: TSHFileInfoW;
  {$ENDIF}
  sfi: TSHFileInfo;
  s: string;
  i: Integer;
begin
  Result := nil;
  try
    Result := TIcon.Create;
    if Large then
      i := SHGFI_LARGEICON
    else
      i := SHGFI_SMALLICON;
    {$IFDEF ANTUNICODE}
    if IsWindowsNT then
    begin
      SHGetFileInfoW2(PWideChar(FileName), FILE_ATTRIBUTE_NORMAL, sfiW, SizeOf(sfiW), SHGFI_ICON or SHGFI_USEFILEATTRIBUTES or i);
      if sfiW.hIcon = 0 then
        FreeAndNil(Result)
      else
        Result.Handle := sfiW.hIcon;
    end
    else
    {$ENDIF}
    begin
      s := FileName;
      SHGetFileInfo(PChar(s), FILE_ATTRIBUTE_NORMAL, sfi, SizeOf(sfi), SHGFI_ICON or SHGFI_USEFILEATTRIBUTES or i);
      if sfi.hIcon = 0 then
        FreeAndNil(Result)
      else
        Result.Handle := sfi.hIcon;
    end;
  except
    FreeAndNil(Result);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function GetDirectoryIcon(const Folder: WideString; const Large: Boolean): TIcon;
{$ELSE}
function GetDirectoryIcon(const Folder: string; const Large: Boolean): TIcon;
{$ENDIF}
var
  {$IFDEF ANTUNICODE}
  sfiW: TSHFileInfoW;
  {$ENDIF}
  sfi: TSHFileInfo;
  s: string;
  i: Integer;
begin
  Result := nil;
  try
    Result := TIcon.Create;
    if Large then
      i := SHGFI_LARGEICON
    else
      i := SHGFI_SMALLICON;
    {$IFDEF ANTUNICODE}
    if IsWindowsNT then
    begin
      SHGetFileInfoW2(PWideChar(Folder), FILE_ATTRIBUTE_DIRECTORY, sfiW, SizeOf(sfiW), SHGFI_ICON or SHGFI_USEFILEATTRIBUTES or i);
      Result.Handle := sfiW.hIcon;
    end
    else
    {$ENDIF}
    begin
      s := Folder;
      SHGetFileInfo(PChar(s), FILE_ATTRIBUTE_DIRECTORY, sfi, SizeOf(sfi), SHGFI_ICON or SHGFI_USEFILEATTRIBUTES or i);
      Result.Handle := sfi.hIcon;
    end;
  except
    if Result <> nil then
      FreeAndNil(Result);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}
               
{$IFDEF ANTUNICODE}
function GetShellPath(csidl: Integer): WideString;
{$ELSE}
function GetShellPath(csidl: Integer): string;
{$ENDIF}
var
  pidl: PItemIDList;
  buf: array[0..MAX_PATH] of Char;
  {$IFDEF ANTUNICODE}
  bufW: array[0..MAX_PATH] of WideChar;
  {$ENDIF}
begin
  Result := '';
  if Succeeded(ShGetSpecialFolderLocation(0, csidl, pidl)) then
  begin
    {$IFDEF ANTUNICODE}
    if IsWindowsNT then
    begin
      if ShGetPathfromIDListW(pidl, bufW) then
        Result := bufW;
    end
    else
    {$ENDIF}
    begin
      if ShGetPathfromIDList(pidl, buf) then
        Result := buf;
    end;
    CoTaskMemFree(pidl);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function GetShellIcon(csidl: Integer; const Large: Boolean): TIcon;
var
  pidl: PItemIDList;
  {$IFDEF ANTUNICODE}
  sfiW: TShFileInfoW;
  {$ENDIF}
  sfi: TShFileInfo;
  i: Integer;
begin
  Result := nil;
  if Succeeded(ShGetSpecialFolderLocation(0, csidl, pidl)) then
  begin
    try
      Result := TIcon.Create;
      if Large then
        i := SHGFI_LARGEICON
      else
        i := SHGFI_SMALLICON;
      {$IFDEF ANTUNICODE}
      if IsWindowsNT then
      begin
        ShGetFileInfoW2(PWideChar(pidl), SHGFI_USEFILEATTRIBUTES, sfiW, SizeOf(sfiW), SHGFI_ICON or SHGFI_PIDL or i);
        Result.Handle := sfiW.hIcon;
      end
      else
      {$ENDIF}
      begin
        ShGetFileInfo(PChar(pidl), SHGFI_USEFILEATTRIBUTES, sfi, SizeOf(sfi), SHGFI_ICON or SHGFI_PIDL or i);
        Result.Handle := sfi.hIcon;
      end;
    except
      if Result <> nil then
        FreeAndNil(Result);
    end;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function GetShellCaption(csidl: Integer): WideString;
{$ELSE}
function GetShellCaption(csidl: Integer): string;
{$ENDIF}
var
  pidl: PItemIDList;
  {$IFDEF ANTUNICODE}
  sfiW: TShFileInfoW;
  {$ENDIF}
  sfi: TShFileInfo;
begin
  Result := '';
  if Succeeded(ShGetSpecialFolderLocation(0, csidl, pidl)) then
  begin
    {$IFDEF ANTUNICODE}
    if IsWindowsNT then
    begin
      ShGetFileInfoW2(PWideChar(pidl), SHGFI_USEFILEATTRIBUTES, sfiW, SizeOf(sfiW), SHGFI_DISPLAYNAME or SHGFI_PIDL);
      Result := sfiW.szDisplayName;
    end
    else
    {$ENDIF}
    begin
      ShGetFileInfo(PChar(pidl), SHGFI_USEFILEATTRIBUTES, sfi, SizeOf(sfi), SHGFI_DISPLAYNAME or SHGFI_PIDL);
      Result := sfi.szDisplayName;
    end;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function GetFileSize(const FileName: TAntFileName): Int64;
var
{$IFDEF ANTUNICODE}
  SearchRec: TSearchRecW;
{$ELSE}
  SearchRec: TSearchRec;
{$ENDIF}
begin
  Result := -1;
  {$IFDEF ANTUNICODE}
  if WideFindFirst(FileName, faAnyFile, SearchRec) = 0 then
  {$ELSE}
  if FindFirst(FileName, faAnyFile, SearchRec) = 0 then
  {$ENDIF}
    Result := (Int64(SearchRec.FindData.nFileSizeHigh) shl 32) + SearchRec.FindData.nFileSizeLow;
  {$IFDEF ANTUNICODE}
  WideFindClose(SearchRec);
  {$ELSE}
  FindClose(SearchRec);
  {$ENDIF}
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function GetFileDates(const FileName: WideString; out Created, Modified, Access: TDateTime): Boolean;
var
  SearchRec: TSearchRecW;
{$ELSE}
function GetFileDates(const FileName: string; out Created, Modified, Access: TDateTime): Boolean;
var
  SearchRec: TSearchRec;
{$ENDIF}
  function Convert(const ft: TFileTime): TDateTime;
  var
    lt: TFileTime;
    st: TSystemTime;
  begin
    Result := MinDouble;
    if FileTimeToLocalFileTime(ft, lt) then
      if FileTimeToSystemTime(lt, st) then
        with st do
          Result := EncodeDateTime(wYear, wMonth, wDay, wHour, wMinute, wSecond, wMilliseconds);
  end;
begin
  Result := False;
  {$IFDEF ANTUNICODE}
  if WideFindFirst(FileName, faAnyFile, SearchRec) = 0 then
  {$ELSE}
  if FindFirst(FileName, faAnyFile, SearchRec) = 0 then
  {$ENDIF}
  begin
    Created := Convert(SearchRec.FindData.ftCreationTime);
    Modified := Convert(SearchRec.FindData.ftLastWriteTime);
    Access := Convert(SearchRec.FindData.ftLastAccessTime);
    Result := True;
  end;
  {$IFDEF ANTUNICODE}
  WideFindClose(SearchRec);
  {$ELSE}
  FindClose(SearchRec);
  {$ENDIF}
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function GetFileModifiedDate(const FileName: WideString): TDateTime;
{$ELSE}
function GetFileModifiedDate(const FileName: string): TDateTime;
{$ENDIF}
var
  DateCreate, DateModif, DateAccess: TDateTime;
begin
  if GetFileDates(FileName, DateCreate, DateModif, DateAccess) then
    Result := DateModif
  else
    Result := 0;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function GetVolumeLabel(const DriveLetter: Char): string;
var
  Drive: string;
  DriveName: PChar;
  p1, p2: Cardinal;
begin
  Result := '';
  Drive := DriveLetter + ':\';
  DriveName := StrAlloc(128);
  if GetVolumeInformation(PChar(Drive), DriveName, 128, nil, p1, p2, nil, 0) then
    SetString(Result, DriveName, StrLen(DriveName));
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function FileOrDirExists(const FileName: WideString): Boolean;
var
  SearchRec: TSearchRecW;
begin
  Result := WideFindFirst(FileName, faAnyFile, SearchRec) = 0;
  WideFindClose(SearchRec);
end;
{$ELSE}
function FileOrDirExists(const FileName: string): Boolean;
var
  SearchRec: TSearchRec;
begin
  Result := FindFirst(FileName, faAnyFile, SearchRec) = 0;
  FindClose(SearchRec);
end;
{$ENDIF}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function ResolveLink(const widepath: WideString): WideString;
{$ELSE}
function ResolveLink(const path: string): string;
{$ENDIF}
// source: Peter Below (TeamB) on http://www.delphigroups.info/2/b3/478354.html
var
  res: HRESULT;
  link: IShellLink;
  storage: IPersistFile;
  filedata: TWin32FindData;
  buf: Array[0..MAX_PATH] of Char;
{$IFNDEF ANTUNICODE}
  widepath: WideString;
{$ENDIF}
begin
  CoInitialize(nil);
  try
    res := CoCreateInstance( CLSID_ShellLink, nil, CLSCTX_INPROC_SERVER, IShellLink, link );
    if not Succeeded(res) then
      OleError(res);
    res := link.QueryInterface( IPersistFile, storage );
    if not Succeeded(res) then
      OleError(res);
  {$IFNDEF ANTUNICODE}
    widepath := path;
  {$ENDIF}
    Result := '';
    If Succeeded( storage.Load( @widepath[1], STGM_READ )) Then
      If Succeeded( link.Resolve( GetActiveWindow, SLR_NOUPDATE )) Then
        If Succeeded( link.GetPath( buf, sizeof(buf),
                                    filedata, SLGP_UNCPRIORITY ) )
        Then
          Result := buf;
    storage := nil;
    link:= nil;
  finally
    CoUninitialize;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

{$IFDEF ANTUNICODE}
function WideSetCurrentDir(const FileName: WideString): Boolean;
begin
  if IsWindowsNT then
    Result := SetCurrentDirectoryW(PWideChar(FileName))
  else
    Result := SetCurrentDir(FileName);
end;
{$ENDIF}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function CountFolderContents(const Folder: TAntFileName; const CountFolders, CountFiles, Recursive: Boolean): Integer;
var
{$IFDEF ANTUNICODE}
  SearchRec: TSearchRecW;
{$ELSE}
  SearchRec: TSearchRec;
{$ENDIF}
  rc: Integer;
begin
  Result := 0;
  {$IFDEF ANTUNICODE}
  rc := WideFindFirst(Folder + '*.*', faAnyFile, SearchRec);
  {$ELSE}
  rc := FindFirst(Folder + '*.*', faAnyFile, SearchRec);
  {$ENDIF}
  while rc = 0 do
  begin
    if  not ((SearchRec.Name = '.') or (SearchRec.Name = '..')) then
    begin
      if SearchRec.Attr and faDirectory <> 0 then
      begin
        if CountFolders then
          Inc(Result);
        if Recursive then
          Result := Result + CountFolderContents(Folder + SearchRec.Name + PathDelim, CountFolders, CountFiles, True);
      end
      else
        if CountFiles then
          Inc(Result);
    end;
    {$IFDEF ANTUNICODE}
    rc := WideFindNext(SearchRec);
    {$ELSE}
    rc := FindNext(SearchRec);
    {$ENDIF}
  end;
  {$IFDEF ANTUNICODE}
  WideFindClose(SearchRec);
  {$ELSE}
  FindClose(SearchRec);
  {$ENDIF}
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function DirectoryIsEmpty(Directory: string): Boolean;
var
{$IFDEF ANTUNICODE}
  SearchRec: TSearchRecW;
{$ELSE}
  SearchRec: TSearchRec;
{$ENDIF}
  rc, i: Integer;
begin
  Result := False;
  {$IFDEF ANTUNICODE}
  rc := WideFindFirst(IncludeTrailingPathDelimiter(Directory) + '*', faAnyFile, SearchRec);
  {$ELSE}
  rc := FindFirst(IncludeTrailingPathDelimiter(Directory) + '*', faAnyFile, SearchRec);
  {$ENDIF}
  if rc = 0 then
    for i := 1 to 2 do
      if (SearchRec.Name = '.') or (SearchRec.Name = '..') then
        {$IFDEF ANTUNICODE}
        Result := WideFindNext(SearchRec) <> 0;
        {$ELSE}
        Result := FindNext(SearchRec) <> 0;
        {$ENDIF}
  {$IFDEF ANTUNICODE}
  WideFindClose(SearchRec);
  {$ELSE}
  FindClose(SearchRec);
  {$ENDIF}
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function ListDirectory(const ADir: TFileName; const AMask: string): string;
var
  lst: TStringList;
  rc: Integer;
  sr: TSearchRec;
  s: string;
  dt: TDateTime;
begin
  Result := '';
  lst := TStringList.Create;
  try
    rc := FindFirst(IncludeTrailingPathDelimiter(ADir) + AMask, faAnyFile, sr);
    while rc = 0 do
    begin
      dt := FileDateToDateTime(sr.Time);
      s := Format('%s'#9'%d'#9'%s'#9'%s', [
        sr.Name,
        sr.Size,
        FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', dt),
        IfThen((sr.Attr and faDirectory) <> 0, 'D', '')
      ]);
      lst.Add(s);
      rc := FindNext(sr);
    end;
    FindClose(sr);
    Result := lst.Text;
  finally
    lst.Free;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function DeleteFolder(ADirName: string; OnlyIfEmpty: Boolean): boolean;
var fo: TSHFileopStruct; 
begin 
  ADirName := ExcludeTrailingPathDelimiter(Trim(ADirName)); 

  if OnlyIfEmpty then
    if DirectoryIsEmpty(ADirName) then
      Result := RemoveDir(ADirName)
    else
      Result := False
  else
  begin
    FillChar(fo, SizeOf(fo),0);
    with fo do
    begin
      wFunc := FO_DELETE;
      pFrom := PChar(ADirName + #0);
      fFlags := FOF_SILENT or FOF_NOCONFIRMATION;
    end;
    Result := ShFileOperation(fo) = 0;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function CopyFolder(ASourceDir, ATargetDir: string): boolean;
var fo: TSHFileopStruct;
begin
  ASourceDir := ExcludeTrailingPathDelimiter(Trim(ASourceDir));
  ATargetDir := ExcludeTrailingPathDelimiter(Trim(ATargetDir));

  FillChar(fo, SizeOf(fo),0);
  with fo do
  begin
    wFunc := FO_COPY;
    pFrom := PChar(ASourceDir + #0);
    pTo   := PChar(ATargetDir + #0);
    fFlags := FOF_SILENT or FOF_NOCONFIRMATION or FOF_NOCONFIRMMKDIR; 
  end; 
  Result := ShFileOperation(fo) = 0; 
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function GetRealPictureExt(AStream: TStream; const IfPNG, IfJPG, IfGIF, IfBMP, Current: string): string;
var
  Header: string;
begin
  AStream.Seek(0, soFromBeginning);
  SetLength(Header, 10);
  AStream.Read(Header[1], 10);
  if Pos('PNG', Header) > 0 then
    Result := IfPNG
  else
  if Pos('JFIF', Header) > 0 then
    Result := IfJPG
  else
  if Pos('GIF', Header) > 0 then
    Result := IfGIF
  else
  if Pos('BM', Header) = 1 then
    Result := IfBMP
  else
    Result := Current;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}


function IsSameFileSize(const File1, File2: TFileName): Boolean;
var
  Size1, Size2: Int64;
begin
  Size1 := GetFileSize(File1);
  Size2 := GetFileSize(File2);
  Result := Size1 = Size2;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

//const
//  OneHour = 1 / 24;
//  OneSecond = OneHour / 60 / 60;

function IsSameFileAttr(const File1, File2: TFileName; const Allow1hDiff: Boolean = False; const Epsilon: Extended = OneSecond): Boolean;
begin
  Result := IsSameFileSize(File1, File2) and IsSameFileDate(File1, File2, Allow1hDiff, Epsilon);
end;

function IsSameFileDate(const File1, File2: TFileName; const Allow1hDiff: Boolean = False; const Epsilon: Extended = OneSecond): Boolean;
var
  Date1, Date2: TDateTime;
begin
  Date1 := GetFileModifiedDate(File1);
  Date2 := GetFileModifiedDate(File2);
  Result := SameValue(Date1, Date2, Epsilon);
  if not Result and Allow1hDiff then
  begin
    Result := SameValue(Date1, Date2 - OneHour, Epsilon) or SameValue(Date1, Date2 + OneHour, Epsilon);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

// True if S holds valid UTF-8 text that actually needs multi-byte
// sequences to decode (pure ASCII is technically valid UTF-8 too, but
// every single-byte ANSI string already "is" its own correct decoding, so
// there's nothing to distinguish and no reason to route it through here).
function IsValidMultibyteUtf8(const S: string): Boolean;
var
  i, j, n, len: Integer;
  b: Byte;
  ok: Boolean;
begin
  Result := False;
  i := 1;
  len := Length(S);
  while i <= len do
  begin
    b := Byte(S[i]);
    if b < $80 then
    begin
      Inc(i);
      Continue;
    end
    else if (b and $E0) = $C0 then n := 1
    else if (b and $F0) = $E0 then n := 2
    else if (b and $F8) = $F0 then n := 3
    else
      Exit; // not a valid UTF-8 lead byte
    if i + n > len then
      Exit;
    ok := True;
    for j := 1 to n do
      if (Byte(S[i + j]) and $C0) <> $80 then
      begin
        ok := False;
        Break;
      end;
    if not ok then
      Exit;
    Result := True; // found at least one genuine multi-byte sequence
    Inc(i, n + 1);
  end;
end;

// This app's strings are plain (ANSI, codepage-dependent) throughout, since
// it predates Delphi's native Unicode strings - so a filename containing a
// character outside the current ANSI codepage (e.g. U+2044 FRACTION SLASH,
// used in place of "/" in titles like ".hack//SIGN") gets mangled beyond
// recovery the moment Windows hands it to any ANSI file API. Rather than
// touching the filesystem to work around that (a short name isn't always
// available, and creating a same-content link the user didn't ask for is
// unwelcome even when it would work), such a path is stored as UTF-8 bytes
// inside the very same AnsiString field this app has always used - reading
// it back out (WidenStoredPath) recovers the exact original wide path, and
// every OS call that needs to touch the real file goes through one of the
// W* helpers below instead of the plain ANSI one.
//
// This is fully backward compatible: a path that round-trips through the
// current ANSI codepage as-is (the overwhelming majority - anything pure
// ASCII, and most accented text too) is stored completely unchanged, byte
// for byte, exactly as before this fix existed.
function StoreablePathFromWide(const WidePath: WideString): string;
begin
  if WideString(AnsiString(WidePath)) = WidePath then
    Result := WidePath
  else
    Result := UTF8Encode(WidePath);
end;

// The real, exact path to hand to an OS call for a value that came from
// StoreablePathFromWide (or an older catalog entry that never needed it).
function WidenStoredPath(const S: string): WideString;
begin
  if IsValidMultibyteUtf8(S) then
    Result := UTF8Decode(S)
  else
    Result := S; // plain ASCII, or pre-existing legacy ANSI-codepage text -
                 // exactly how this always worked before this fix.
end;

// A human-readable field (a title, not a path - so unlike StoreablePathFromWide
// it's free to lose exact fidelity) built entirely from characters that
// display correctly in this app's plain ANSI text controls: everything
// that fits the current codepage is kept as-is, common "forbidden slash"
// stand-ins (used in titles like ".hack//SIGN" since real "/" can't be in
// a filename) are restored to a real "/" or "\", and anything else
// unmappable becomes "_" - so this NEVER produces the mojibake a raw UTF-8
// StoreablePathFromWide value shows when painted through an ANSI control.
function MakeAnsiDisplayText(const WideText: WideString): string;
var
  i: Integer;
  ch: WideChar;
begin
  Result := '';
  for i := 1 to Length(WideText) do
  begin
    ch := WideText[i];
    if WideString(AnsiString(ch)) = WideString(ch) then
      Result := Result + string(AnsiString(ch))
    else if (ch = WideChar($2044)) or (ch = WideChar($2215)) or (ch = WideChar($29F8)) then
      Result := Result + '/'
    else if (ch = WideChar($2216)) then
      Result := Result + '\'
    else
      Result := Result + '_';
  end;
end;

function WFileExists(const S: string): Boolean;
var
  Attrs: DWORD;
begin
  Attrs := GetFileAttributesW(PWideChar(WidenStoredPath(S)));
  Result := (Attrs <> DWORD($FFFFFFFF)) and (Attrs and FILE_ATTRIBUTE_DIRECTORY = 0);
end;

function WGetFileSize64(const S: string; out Size: Int64): Boolean;
var
  Data: TWin32FileAttributeData;
begin
  Result := GetFileAttributesExW(PWideChar(WidenStoredPath(S)), GetFileExInfoStandard, @Data);
  if Result then
    Size := (Int64(Data.nFileSizeHigh) shl 32) + Data.nFileSizeLow
  else
    Size := 0;
end;

function SelectFilesUnicodeSafe(OwnerWnd: HWND; const Filter, InitialDir, Title: string;
  AllowMultiSelect: Boolean; FileNames: TStrings): Boolean;
var
  ofn: TOpenFilenameW;
  Buf: array[0..65535] of WideChar;
  WFilter, WInitialDir, WTitle, DirPart, FilePart: WideString;
  P: PWideChar;
begin
  FillChar(Buf, SizeOf(Buf), 0);
  WFilter := WideString(StringReplace(Filter, '|', #0, [rfReplaceAll])) + WideChar(#0);
  WInitialDir := InitialDir;
  WTitle := Title;

  FillChar(ofn, SizeOf(ofn), 0);
  ofn.lStructSize := SizeOf(ofn);
  ofn.hWndOwner := OwnerWnd;
  ofn.lpstrFilter := PWideChar(WFilter);
  ofn.lpstrFile := @Buf[0];
  ofn.nMaxFile := Length(Buf);
  ofn.lpstrInitialDir := PWideChar(WInitialDir);
  ofn.lpstrTitle := PWideChar(WTitle);
  ofn.Flags := OFN_EXPLORER or OFN_FILEMUSTEXIST or OFN_PATHMUSTEXIST or OFN_HIDEREADONLY or OFN_ENABLESIZING;
  if AllowMultiSelect then
    ofn.Flags := ofn.Flags or OFN_ALLOWMULTISELECT;

  Result := GetOpenFileNameW(ofn);
  if not Result then
    Exit;

  FileNames.Clear;
  P := @Buf[0];
  DirPart := PWideChar(P);
  Inc(P, Length(DirPart) + 1);
  if P^ = #0 then
    // Single file: the buffer holds the full path directly.
    FileNames.Add(StoreablePathFromWide(DirPart))
  else
  begin
    if (Length(DirPart) = 0) or (DirPart[Length(DirPart)] <> '\') then
      DirPart := DirPart + '\';
    while P^ <> #0 do
    begin
      FilePart := PWideChar(P);
      FileNames.Add(StoreablePathFromWide(DirPart + FilePart));
      Inc(P, Length(FilePart) + 1);
    end;
  end;
end;

initialization
  Randomize;
end.
