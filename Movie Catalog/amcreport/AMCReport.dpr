program AMCReport;

uses
  Graphics in '..\DelphiFix\Graphics.pas',
  JConsts in '..\..\DelphiFix\JConsts.pas',
  JPEG in '..\..\DelphiFix\JPEG.pas',
  StdCtrls in '..\..\DelphiFix\StdCtrls.pas',
  ComCtrls in '..\..\DelphiFix\ComCtrls.pas',
  TB2Dock in '..\..\DelphiFix\TB2Dock.pas',
  functions_files in '..\..\Common\functions_files.pas',
  regexpr in '..\..\Compos\Regexpr\regexpr.pas',
  Forms,
  main in 'main.pas' {Form1},
  fields in '..\fields.pas',
  FR_Class,
  FR_Desgn;

{$R *.res}
{$R MANIFEST.RES}

begin
  Application.Initialize;
  Application.ShowMainForm := False;
  Application.Title := 'Report Designer for RMovieDatabase';
  Application.CreateForm(TForm1, Form1);
  Form1.Execute;
end.

