unit DarkTheme;

interface

uses
  Windows, Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls,
  ComCtrls, CheckLst, TypInfo, CommCtrl, base, messageform;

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

// Same as ApplyDarkWindowTheme, but also recurses into every native child
// window (Win32 HWND, not just VCL child controls). Needed for components
// whose actual scrollbar is a separate native child window nested inside
// the control's own handle (e.g. THTMLViewer) rather than a non-client
// scrollbar on the control's own handle.
procedure ApplyDarkWindowThemeRecursive(AHandle: HWND);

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

  { BevelOuter/BevelInner are only protected on TCustomPanel (TPanel
    republishes them as published). }
  TCustomPanelAccess = class(TCustomPanel);

  { OnCustomDrawItem is only protected on TCustomListView (TListView
    republishes it as published). }
  TCustomListViewAccess = class(TCustomListView);

  { Same protected/published split as above, for TCustomTreeView/TTreeView. }
  TCustomTreeViewAccess = class(TCustomTreeView);

  { A themed (ComCtl32 v6) TListView paints unselected item/subitem text
    with the OS theme's own text color, ignoring the control's Font.Color
    property outright - e.g. the Scripting window's script options/
    parameters/limitations lists (getscript.pas) stayed dark-on-dark.
    Forcing the canvas font color during NM_CUSTOMDRAW is the standard
    workaround. Needs a method (not a plain procedure) since OnCustomDrawItem
    is an "of object" event. }
  TListViewDarkDrawer = class
    procedure CustomDrawItem(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: Boolean);
  end;

  { Same fix, for TTreeView (e.g. the script "pick a result" tree in
    getscript_picktree.pas - "Titles search results" and its children). }
  TTreeViewDarkDrawer = class
    procedure CustomDrawItem(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: Boolean);
  end;

function SetWindowTheme(hWnd: HWND; pszSubAppName, pszSubIdList: PWideChar): HRESULT; stdcall; external 'uxtheme.dll' name 'SetWindowTheme';

var
  ListViewDarkDrawer: TListViewDarkDrawer;
  TreeViewDarkDrawer: TTreeViewDarkDrawer;

procedure TListViewDarkDrawer.CustomDrawItem(Sender: TCustomListView; Item: TListItem;
  State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  Sender.Canvas.Font.Color := DarkText;
  DefaultDraw := True;
end;

procedure TTreeViewDarkDrawer.CustomDrawItem(Sender: TCustomTreeView; Node: TTreeNode;
  State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  Sender.Canvas.Font.Color := DarkText;
  DefaultDraw := True;
end;

procedure ApplyDarkWindowTheme(AHandle: HWND);
begin
  if AHandle = 0 then Exit;
  try
    SetWindowTheme(AHandle, 'DarkMode_Explorer', nil);
  except
    // Older Windows without dark mode support: ignore.
  end;
end;

procedure ApplyDarkWindowThemeRecursive(AHandle: HWND);
var
  Child: HWND;
begin
  if AHandle = 0 then Exit;
  ApplyDarkWindowTheme(AHandle);
  Child := GetWindow(AHandle, GW_CHILD);
  while Child <> 0 do
  begin
    ApplyDarkWindowThemeRecursive(Child);
    Child := GetWindow(Child, GW_HWNDNEXT);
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

procedure ThemeOneControl(AControl: TControl);
var
  IsEditLike: Boolean;
begin
  SetFontColor(AControl, DarkText);

  IsEditLike := (AControl is TCustomEdit) or (AControl is TCustomComboBox) or
    (AControl is TCustomListBox) or (AControl is TCheckListBox) or
    (AControl is TCustomListView) or (AControl is TCustomTreeView);

  if IsEditLike then
  begin
    SetControlColor(AControl, DarkBgEdit);
    { A themed (ComCtl32 "Explorer" visual style) ListView/TreeView draws
      unselected/non-hot item text via DrawThemeText, which reads its color
      straight from the visual style's own color table and ignores whatever
      text color OnCustomDrawItem sets on the canvas - only the
      selected/hot states happened to come out readable (e.g. the Scripting
      window's script options/parameters lists, or the "pick a search
      result" tree, stayed dark-on-dark otherwise). Stripping the theme from
      the control's handle drops it back to plain GDI text drawing, which
      does respect the custom-draw font color in every state. }
    if AControl is TCustomListView then
    begin
      SetWindowTheme(TCustomListViewAccess(AControl).Handle, '', '');
      if not Assigned(TCustomListViewAccess(AControl).OnCustomDrawItem) then
        TCustomListViewAccess(AControl).OnCustomDrawItem := ListViewDarkDrawer.CustomDrawItem;
      { OnCustomDrawItem's per-item text color only reliably applies in
        Report view - in Icon/SmallIcon/List view (e.g. the Scripting
        window's script browser, lstScripts) the label text ignores it and
        keeps using the control's built-in default, which the theme strip
        above doesn't touch. LVM_SETTEXTCOLOR sets that built-in default
        directly and is respected in every view style. }
      SendMessage(TCustomListViewAccess(AControl).Handle, LVM_SETTEXTCOLOR, 0, ColorToRGB(DarkText));
      SendMessage(TCustomListViewAccess(AControl).Handle, LVM_SETTEXTBKCOLOR, 0, ColorToRGB(DarkBgEdit));
      SendMessage(TCustomListViewAccess(AControl).Handle, LVM_SETBKCOLOR, 0, ColorToRGB(DarkBgEdit));
    end
    else if AControl is TCustomTreeView then
    begin
      SetWindowTheme(TCustomTreeViewAccess(AControl).Handle, '', '');
      if not Assigned(TCustomTreeViewAccess(AControl).OnCustomDrawItem) then
        TCustomTreeViewAccess(AControl).OnCustomDrawItem := TreeViewDarkDrawer.CustomDrawItem;
    end;
  end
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
    { Native tab headers (TTabControl/TPageControl, e.g. the movie-fields
      view's MovieFields/CustomFields/AllFields/Extras strip) are always
      OS-drawn. Owner-drawing them to go dark turned out unreliable in this
      codebase - the native control never issued the paint notification
      here despite OwnerDraw/OnDrawTab being correctly set, through several
      fix attempts - so they're left native/light, keeping the caption text
      legible; same tradeoff as the native push buttons and spin controls
      elsewhere in the app. }
  end;

  { ApplyDarkWindowTheme (SetWindowTheme 'DarkMode_Explorer', an OS dark
    scrollbar/header skin) is deliberately never called on a TCustomTreeView
    (e.g. the Preferences dialog's navigation tree) - applying that specific
    theme caused a runtime error 217 deep inside VCL's own
    TCustomTreeView.CustomDrawItem on app shutdown. That's a different call
    from the theme-stripping (SetWindowTheme '','') above. }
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
  ListViewDarkDrawer := TListViewDarkDrawer.Create;
  TreeViewDarkDrawer := TTreeViewDarkDrawer.Create;
  base.OnBaseDlgCreate := BaseDlgCreateHook;
  base.OnBaseDlgShow := BaseDlgShowHook;
  messageform.OnMessageWinShow := MessageWinShowHook;

finalization
  base.OnBaseDlgCreate := nil;
  base.OnBaseDlgShow := nil;
  messageform.OnMessageWinShow := nil;
  ListViewDarkDrawer.Free;
  TreeViewDarkDrawer.Free;

end.
