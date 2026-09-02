unit functions_tbx;

interface

uses
  SysUtils,

  TBXDkPanels,

  ConstValues, Global;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure LoadButtonIcon(AButton: TTBXButton; const AIndex: TIconIndex; const ClearCaption: Boolean = True);

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure LoadButtonIcon(AButton: TTBXButton; const AIndex: TIconIndex; const ClearCaption: Boolean = True);
begin
  if ClearCaption then
    AButton.Caption := '';
  AButton.ButtonStyle := bsFlat;
  AButton.Images := ToolbarImages;
  AButton.ImageIndex := Ord(AIndex);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
