unit sort;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,

  framefields, movieclass, TBXDkPanels;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  TSortWin = class(TForm)
    Fields: TFieldsFrame;
    BtnSortOrder: TTBXButton;
    procedure FormCreate(Sender: TObject);
    procedure BtnSortOrderClick(Sender: TObject);
    procedure FieldsLbSelectedMouseDown(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
  private
  public
  end;

var
  SortWin: TSortWin;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

{$R *.DFM}

uses
  fields, Global, ConstValues, functions_tbx;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TSortWin.FormCreate(Sender: TObject);
begin
  LoadButtonIcon(BtnSortOrder, ICON_SORTDESCEND);
  Font.Name := Graphics.DefFontData.Name;
  Font.Charset := Graphics.DefFontData.Charset;
  Translator.Translate(Fields);
  Translator.Translate(Self);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TSortWin.BtnSortOrderClick(Sender: TObject);
var
  idx: integer;
  s: TString;
  str: string;
begin
  idx := Fields.LbSelected.ItemIndex;
  if idx <> -1 then
    with Fields.LbSelected.Items do
    begin
      s := TString(Objects[idx]);
      if (Length(s.str) > 0) and (s.str[1] = '-') then
      begin
        str := s.str;
        System.Delete(str, 1, 1);
        s.str := str;
        Strings[idx] := Copy(Strings[idx], 4, Length(Strings[idx]));
      end
      else
      begin
        s.str := '-' + s.str;
        Strings[idx] := ' - ' + Strings[idx];
      end;
    end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TSortWin.FieldsLbSelectedMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbRight then
    BtnSortOrderClick(Sender);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
