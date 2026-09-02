unit PictureDragDrop;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, base, StdCtrls, FramePictureSelectionOptions, AntCorelButton,
  AntAutoHintLabel, ExtCtrls;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  TPictureDragDropWin = class(TBaseDlg)
    Options: TPictureSelectOptionsFrame;
    CBDoNotAsk: TCheckBox;
    procedure btn1Click(Sender: TObject);
  private
  public
    function Execute(var ImportMethod: TPictureSelectOption; out DoNotAsk: Boolean): Boolean;
    procedure Translate; override;
  end;

implementation

{$R *.dfm}

uses
  functions_files, Global;

{-------------------------------------------------------------------------------
  TPictureDragDropWin
-------------------------------------------------------------------------------}

function TPictureDragDropWin.Execute(var ImportMethod: TPictureSelectOption; out DoNotAsk: Boolean): Boolean;
begin
  Options.Selected := ImportMethod;
  Result := ShowModal = mrOk;
  ImportMethod := Options.Selected;
  DoNotAsk := CBDoNotAsk.Checked;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TPictureDragDropWin.btn1Click(Sender: TObject);
begin
  functions_files.LaunchHelp(HelpContext);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TPictureDragDropWin.Translate;
begin
  inherited;
  Translator.Translate(Options);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
