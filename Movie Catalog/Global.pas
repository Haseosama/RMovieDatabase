unit Global;

interface

uses
  SysUtils, Controls, ImgList,

  AntTranslator,

  ProgramSettings, MessageForm, InputForm, Progress, StringFilter;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

var
  Settings: TSettings;
  Translator: TAntTranslator;
  ToolbarImages: TCustomImageList;
  MessageWin: TMessageWin;
  InputWin: TInputWin;
  ProgressWin: TProgressWin;

function CheckVersion(const Major, Minor, Revision: Integer; CurVersion: string = ''): Boolean; overload;
function CheckVersion(AVersion: string; CurVersion: string = ''): Boolean; overload;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

uses
  Windows,

  ConstValues, functions_files, functions_str;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function CheckVersion(const Major, Minor, Revision: Integer; CurVersion: string = ''): Boolean;
var
  Zero: Integer;
begin
  Zero := Integer('0');
  if CurVersion = '' then
    CurVersion := strScriptEngineVersion;
  Result := False;
  if Major < (Integer(CurVersion[1]) - Zero) then
    Result := True
  else
    if Major = (Integer(CurVersion[1]) - Zero) then
      if Minor < (Integer(CurVersion[3]) - Zero) then
        Result := True
      else
        if Minor = (Integer(CurVersion[3]) - Zero) then
          if Revision <= (Integer(CurVersion[5]) - Zero) then
            Result := True;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function CheckVersion(AVersion: string; CurVersion: string = ''): Boolean;
var
  Major, Minor, Revision: string;
  s: string;
begin
  Assert(False, 'Never tested');
  if CurVersion = '' then
    CurVersion := strScriptEngineVersion;
  Split(AVersion, '.', Major, s, True);
  AVersion := s;
  Split(Aversion, '.', Minor, s, True);
  AVersion := s;
  Split(AVersion, '.', Revision, s, True);
  Result := CheckVersion(StrToIntDef(Major, 0), StrToIntDef(Minor, 0), StrToIntDef(Revision, 0), CurVersion);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
