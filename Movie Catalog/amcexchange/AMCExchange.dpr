library amcexchange;

uses
  SysUtils,
  Classes,
  MovieClass in '..\movieclass.pas',
  ConstValues in '..\constvalues.pas',
  fields in '..\fields.pas',
  datamodule in 'datamodule.pas' {DLLDataModule: TDataModule},
  interfaces in '..\interfaces.pas',
  WrappedQuery in 'WrappedQuery.pas',
  ExpressionParser in '..\ExpressionParser.pas',
  movieclass_old in '..\movieclass_old.pas';

{$R *.res}

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

function CreateAdoQuery: IWrappedQuery;
begin
  Result := TWrappedAdoQuery.Create;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------

function CreateMlbQuery: IWrappedQuery;
begin
  Result := TWrappedMlbQuery.Create;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

exports
  CreateAdoQuery;
//  CreateMlbQuery,
//  ImportBDV,
//  ImportDivxMgr,
//  GetNextMovie;
begin
end.
