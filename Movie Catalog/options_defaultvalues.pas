unit options_defaultvalues;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, base, framemovie, StdCtrls, ComCtrls, ExtCtrls,

  AntCorelButton, AntAutoHintLabel, AntJvExControls, AntJvToolEdit;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  TDefaultValuesWin = class(TBaseDlg)
    PanelMovie: TPanel;
    FrmMovie: TMovieFrame;
    procedure btn3Click(Sender: TObject);
    procedure btn2Click(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
  protected
    procedure LoadOptions; override;
    procedure SaveOptions; override;
  public
    procedure Translate; override;
  end;

var
  DefaultValuesWin: TDefaultValuesWin;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

uses
  Global, movieclass;

{$R *.dfm}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TDefaultValuesWin.btn3Click(Sender: TObject);
var
  bChecked: Boolean;
  iColorTag: Integer;
begin
  with Settings.rOptions.rMovieInformation.rDefaultMovie do
  begin
    bChecked := Values.bChecked;
    iColorTag := Values.iColorTag;
    Values.InitFields;
    Values.bChecked := bChecked;
    Values.iColorTag := iColorTag;
    FrmMovie.LoadFromObject(Values);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TDefaultValuesWin.LoadOptions;
begin
  with Settings.rOptions.rMovieInformation.rDefaultMovie do
  begin
    Self.Width := WindowWidth;
    Self.Height := WindowHeight;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TDefaultValuesWin.SaveOptions;
begin
  with Settings.rOptions.rMovieInformation.rDefaultMovie do
  begin
    WindowWidth := Self.Width;
    WindowHeight := Self.Height;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TDefaultValuesWin.btn2Click(Sender: TObject);
begin
  with Settings.rOptions.rMovieInformation.rDefaultMovie do
  begin
    FrmMovie.SaveToObject(Values);
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TDefaultValuesWin.FormShow(Sender: TObject);
begin
  inherited;
  FrmMovie.EMedia.SetFocus;
  FrmMovie.LoadFromObject(Settings.rOptions.rMovieInformation.rDefaultMovie.Values);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TDefaultValuesWin.Translate;
begin
  inherited;
  Translator.Translate(FrmMovie);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
