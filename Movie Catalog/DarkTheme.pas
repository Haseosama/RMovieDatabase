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
  Windows, Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls,
  ComCtrls, CheckLst, TypInfo, base, messageform;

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

// Forces an immediate, recursive repaint of a window and all its children.
procedure ForceFullRepaint(AHandle: HWND);

// Applies Windows' native dark scrollbar/header rendering to a control's
// handle, when supported by the OS. Harmless no-op otherwise.
procedure ApplyDarkWindowTheme(AHandle: HWND);

implementation

type
  { TWinControl.Color is only *protected* - most concrete descendants
    (TPanel, TForm, TEdit...) republish it as published, but some internal
    ones (e.g. THTMLViewer's inner TPaintPanel rendering surface) don't, so
    RTTI-based property lookup silently finds nothing on those. Casting
    through a same-unit descendant of TWinControl gives compile-time access
    to the protected property regardless of the object's real class, and
    writes to the real (inherited) field - a standard, safe Delphi idiom. }
  TWinControlAccess = class(TWinControl);

  { OwnerDraw/OnDrawTab/Tabs are likewise only protected on TCustomTabControl
    itself (TTabControl/TPageControl republish them as published). }
  TCustomTabControlAccess = class(TCustomTabControl);

  { BevelOuter/BevelInner are only protected on TCustomPanel (TPanel
    republishes them as published). }
  TCustomPanelAccess = class(TCustomPanel);

  TDarkTabPainter = class
  public
    procedure DrawTab(Control: TCustomTabControl; TabIndex: Integer;
      const ARect: TRect; Active: Boolean);
  end;

var
  TabPainter: TDarkTabPainter;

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

procedure ForceFullRepaint(AHandle: HWND);
begin
  if AHandle = 0 then Exit;
  RedrawWindow(AHandle, nil, 0,
    RDW_INVALIDATE or RDW_ERASE or RDW_ALLCHILDREN or RDW_UPDATENOW);
end;

procedure SetControlColor(AControl: TControl; AColor: TColor);
begin
  if AControl is TWinControl then
    TWinControlAccess(AControl).Color := AColor;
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

procedure TDarkTabPainter.DrawTab(Control: TCustomTabControl; TabIndex: Integer;
  const ARect: TRect; Active: Boolean);
var
  Caption: string;
  R: TRect;
  TabsList: TStrings;
  X, Y: Integer;
begin
  R := ARect;
  with Control.Canvas do
  begin
    if Active then
      Brush.Color := DarkBgEdit
    else
      Brush.Color := DarkBgForm;
    Brush.Style := bsSolid;
    FillRect(R);

    TabsList := TCustomTabControlAccess(Control).Tabs;
    if (TabIndex >= 0) and (TabIndex < TabsList.Count) then
      Caption := TabsList[TabIndex]
    else
      Caption := '';

    { Plain Delphi Canvas API (Font.Color + TextOut) rather than raw
      SetTextColor/DrawText - keeps the font/color state entirely inside
      TCanvas's own bookkeeping instead of racing its DC synchronization. }
    Font.Color := DarkText;
    Brush.Style := bsClear;
    X := R.Left + ((R.Right - R.Left) - TextWidth(Caption)) div 2;
    Y := R.Top + ((R.Bottom - R.Top) - TextHeight(Caption)) div 2;
    TextOut(X, Y, Caption);
    Brush.Style := bsSolid;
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
    SetControlColor(AControl, DarkBgEdit)
  else
  begin
    SetControlColor(AControl, DarkBgForm);
    SetBrushColor(AControl, DarkBgForm);
    { A plain full-cover decorative TShape (no border, filling its whole
      parent) is only ever there to paint a flat background - and doesn't
      reliably repaint itself the first time its Brush.Color changes, since
      it has no window handle of its own to invalidate. Hiding it lets the
      parent's own (reliably-repainting) Color show through instead. }
    if (AControl is TShape) and (TShape(AControl).Align = alClient) and
       (TShape(AControl).Pen.Style = psClear) then
      TShape(AControl).Visible := False;
    { Panel/GroupBox 3D bevels are painted with fixed clBtnHighlight/
      clBtnShadow system colors, not with the panel's own Color - they'd
      show up as light edges regardless of any color we set. Flattening
      them avoids that; the panel's own dark fill still separates areas. }
    if AControl is TCustomPanel then
    begin
      TCustomPanelAccess(AControl).BevelOuter := bvNone;
      TCustomPanelAccess(AControl).BevelInner := bvNone;
    end;
    { Native tab headers (TTabControl/TPageControl) are always OS-drawn in
      the system's light colors unless we own-draw them ourselves. }
    if AControl is TCustomTabControl then
    begin
      TCustomTabControlAccess(AControl).OwnerDraw := True;
      TCustomTabControlAccess(AControl).OnDrawTab := TabPainter.DrawTab;
    end;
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

procedure BaseDlgShowHook(Sender: TObject);
begin
  { At FormCreate time the dialog isn't on screen yet; a couple of controls
    don't reliably repaint themselves the very first time their colors
    change before the window is actually shown, so give them a nudge once
    the window is fully realized. }
  if DarkThemeEnabled and (Sender is TWinControl) then
    ForceFullRepaint(TWinControl(Sender).Handle);
end;

procedure MessageWinShowHook(Sender: TObject);
begin
  if DarkThemeEnabled and (Sender is TWinControl) then
  begin
    ApplyDarkTheme(TControl(Sender));
    ForceFullRepaint(TWinControl(Sender).Handle);
  end;
end;

initialization
  TabPainter := TDarkTabPainter.Create;
  base.OnBaseDlgCreate := BaseDlgCreateHook;
  base.OnBaseDlgShow := BaseDlgShowHook;
  messageform.OnMessageWinShow := MessageWinShowHook;

finalization
  base.OnBaseDlgCreate := nil;
  base.OnBaseDlgShow := nil;
  messageform.OnMessageWinShow := nil;
  TabPainter.Free;

end.
