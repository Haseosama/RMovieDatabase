unit import2_frameQuery;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  ExtCtrls, StdCtrls, Dialogs, Menus, ActnList, ComCtrls,

  TB2Item, TBX, TBXDkPanels,
  AntJvLinkLabel, AntStringList,

  ProgramSettings, MovieClass, import2_frame, import2_engines, ElTree;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  TImportFrameQuery = class(TImportFrame)
    btnQueryExec: TTBXButton;
    edtQueryWhere: TEdit;
    grpQuery: TGroupBox;
    lblQuerySelect: TLabel;
    lblQueryWhere: TLabel;
    edtQueryFrom: TComboBox;
    procedure btnReloadClick(Sender: TObject);
  private
  public
    constructor Create(Owner: TForm; Engine: TImportEngine;
      const ImportType: string; CustomFieldsProperties: TCustomFieldsProperties;
      CommonSettings: TImportCommonSettings);
    procedure LoadSettings; override;
    procedure SaveSettings; override;
  end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

{$R *.dfm}

uses
  ConstValues, Global, functions_tbx;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

constructor TImportFrameQuery.Create(Owner: TForm; Engine: TImportEngine;
  const ImportType: string; CustomFieldsProperties: TCustomFieldsProperties;
  CommonSettings: TImportCommonSettings);
begin
  inherited;
  LoadButtonIcon(btnQueryExec, ICON_DEBUGRUN);
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TImportFrameQuery.LoadSettings;
begin
  inherited;
  with Settings.rImport.rQuery do
  begin
    edtQueryFrom.Text := From;
    edtQueryWhere.Text := Where;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TImportFrameQuery.SaveSettings;
begin
  inherited;
  with Settings.rImport.rQuery do
  begin
    From := edtQueryFrom.Text;
    Where := edtQueryWhere.Text;
  end;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

procedure TImportFrameQuery.btnReloadClick(Sender: TObject);
begin
  if FImportEngine is TImportEngineMdb then
    TImportEngineMdb(FImportEngine).ListTables(edtSourceFile.Text, edtQueryFrom.Items);
  inherited;
end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
