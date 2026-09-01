(************************************************************************
 *                                                                      *
 *   Dark theme support for Ant Movie Catalog                           *
 *                                                                      *
 *   Recolors standard VCL controls recursively. TBX toolbars/menus     *
 *   are handled separately by the 'AntDark' TBX theme (see             *
 *   TBXAntDarkTheme.pas) and are skipped here.                         *
 *                                                                      *
 ************************************************************************)

unit DarkTheme;

interface

uses
  Windows, Classes, Graphics, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls,
  CheckLst, TypInfo, base;

const
  DarkBgForm     = TColor($2D2D30); // dialogs, panels, group boxes
  DarkBgEdit     = TColor($1E1E1E); // text edit / list content background
  DarkText       = TColor($E6E6E6);
  DarkTextDim    = TColor($808080); // disabled / secondary text
  DarkBorder     = TColor($3F3F46);
  DarkSelection  = TColor($3399FF);
  DarkSelText    = TColor(clWhite);

var
  DarkThemeEnabled: Boolean = False;

// Recursively applies the dark palette to a form (or any container) and
// all of its child controls. No-op when DarkThemeEnabled is False.
procedure ApplyDarkTheme(AControl: TControl);

// Applies Windows' native dark scrollbar/header rendering to a control's
// handle, when supported by the OS. Harmless no-op otherwise.
procedure ApplyDarkWindowTheme(AHandle: HWND);

implementation

function SetWindowTheme(hWnd: HWND; pszSubAppName, pszSubIdList: PWideChar): HRESULT; stdcall; external 'uxtheme.dll' name 'SetWindowTheme';

procedure ApplyDarkWindowTheme(AHandle: HWND);
begin
  if AHandle = 0 then Exit;
  try
    SetWindowTheme(AHandle, 'DarkMode_Explorer', nil);
  except
    // Older Windows without dark mode support: ignore.
  end;
end;

{ Sets a TColor-typed published property by name, if the object has one.
  Works across the many VCL classes that each redeclare Color/Font at a
  different point in their hierarchy, without needing to know which. }
procedure SetColorProp(AObject: TObject; const APropName: string; AColor: TColor);
var
  PropInfo: PPropInfo;
begin
  PropInfo := GetPropInfo(AObject, APropName);
  if (PropInfo <> nil) and (PropInfo^.PropType^^.Kind = tkInteger) then
    SetOrdProp(AObject, PropInfo, AColor);
end;

procedure SetFontColor(AObject: TObject; AColor: TColor);
var
  PropInfo: PPropInfo;
  FontObj: TObject;
begin
  PropInfo := GetPropInfo(AObject, 'Font');
  if (PropInfo <> nil) and (PropInfo^.PropType^^.Kind = tkClass) then
  begin
    FontObj := GetObjectProp(AObject, PropInfo);
    if FontObj is TFont then
      TFont(FontObj).Color := AColor;
  end;
end;

{ Decorative TShape banners (used e.g. in the About dialog header) fill
  themselves via Brush.Color, not the ordinary Color property. }
procedure SetBrushColor(AObject: TObject; AColor: TColor);
var
  PropInfo: PPropInfo;
  BrushObj: TObject;
begin
  PropInfo := GetPropInfo(AObject, 'Brush');
  if (PropInfo <> nil) and (PropInfo^.PropType^^.Kind = tkClass) then
  begin
    BrushObj := GetObjectProp(AObject, PropInfo);
    if BrushObj is TBrush then
      TBrush(BrushObj).Color := AColor;
  end;
end;

procedure ThemeOneControl(AControl: TControl);
var
  IsEditLike: Boolean;
begin
  SetFontColor(AControl, DarkText);

  IsEditLike := (AControl is TCustomEdit) or (AControl is TCustomComboBox) or
    (AControl is TCustomListBox) or (AControl is TCheckListBox) or
    (AControl is TCustomListView) or (AControl is TCustomTreeView);

  if IsEditLike then
    SetColorProp(AControl, 'Color', DarkBgEdit)
  else
  begin
    SetColorProp(AControl, 'Color', DarkBgForm);
    SetBrushColor(AControl, DarkBgForm);
  end;

  if IsEditLike and (AControl is TWinControl) and TWinControl(AControl).HandleAllocated then
    ApplyDarkWindowTheme(TWinControl(AControl).Handle);
end;

procedure ApplyDarkTheme(AControl: TControl);
var
  i: Integer;
begin
  if not DarkThemeEnabled then Exit;
  if AControl = nil then Exit;

  { TBX containers paint their own client area via the 'AntDark' TBX theme,
    but still fall back to their raw Color property for any uncovered
    background, so themeing them too is harmless and sometimes necessary
    (e.g. floating/docked tool windows). Their plain VCL children (e.g. the
    search Edit/ComboBox embedded in a toolbar) always need theming. }
  ThemeOneControl(AControl);

  if AControl is TWinControl then
    for i := 0 to TWinControl(AControl).ControlCount - 1 do
      ApplyDarkTheme(TWinControl(AControl).Controls[i]);
end;

procedure BaseDlgCreateHook(Sender: TObject);
begin
  ApplyDarkTheme(TControl(Sender));
end;

initialization
  base.OnBaseDlgCreate := BaseDlgCreateHook;

finalization
  base.OnBaseDlgCreate := nil;

end.
