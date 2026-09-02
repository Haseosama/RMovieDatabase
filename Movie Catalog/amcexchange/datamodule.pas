unit datamodule;

interface

uses
  SysUtils, Classes, DB, ADODB,

  functions_str, MovieClass;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

type
  TDLLDataModule = class(TDataModule)
    ADOQuery: TADOQuery;
    ADOConn: TADOConnection;
  private
  public
  end;

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

implementation

{$R *.dfm}

const
  ConnectStringAccess = 'Provider=Microsoft.Jet.OLEDB.4.0;Data Source=%s;Mode=Read;Persist Security Info=False';

{-------------------------------------------------------------------------------
-------------------------------------------------------------------------------}

end.
