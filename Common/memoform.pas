unit memoform;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, base, StdCtrls, AntCorelButton, AntAutoHintLabel, ExtCtrls;

type
  TMemoWin = class(TBaseDlg)
    edtMemo: TMemo;
    procedure FormShow(Sender: TObject);
  private
  public
    function Execute(const WindowCaption: string; var MemoText: string): Boolean;
  end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

{$R *.dfm}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TMemoWin.FormShow(Sender: TObject);
begin
  inherited;
  edtMemo.SetFocus;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function TMemoWin.Execute(const WindowCaption: string; var MemoText: string): Boolean;
begin
  Caption := WindowCaption;
  edtMemo.Lines.Text := MemoText;
  Result := ShowModal = mrOk;
  if Result then
    MemoText := edtMemo.Lines.Text;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
