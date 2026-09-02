unit inputform;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, base, StdCtrls, ComCtrls, ExtCtrls,

  AntCorelButton, AntAutoHintLabel;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  TInputWin = class(TBaseDlg)
    lblPrompt: TLabel;
    edtInput: TEdit;
    procedure FormShow(Sender: TObject);
  private
  public
    function Execute(const WindowCaption, Prompt: string; var InputText: string): Boolean;
  end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

{$R *.dfm}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function TInputWin.Execute(const WindowCaption, Prompt: string; var InputText: string): Boolean;
begin
  Caption := WindowCaption;
  lblPrompt.Caption := Prompt;
  edtInput.Text := InputText;
  Result := ShowModal = mrOk;
  if Result then
    InputText := edtInput.Text;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TInputWin.FormShow(Sender: TObject);
begin
  edtInput.SetFocus;
  edtInput.SelectAll;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
