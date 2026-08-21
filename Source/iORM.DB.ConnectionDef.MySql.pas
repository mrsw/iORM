unit iORM.DB.ConnectionDef.MySql;

interface

uses
  System.Classes,
  iORM.DB.Interfaces,
  iORM.CommonTypes,
  iORM.DBBuilder.Interfaces,
  iORM.DB.ConnectionDef,
  iORM.DB.ConnectionDef.Interfaces,
  iORM.ConnectionInfo.Interfaces

  ;


type
  // Class for MySQL connection
  TioMySQLConnectionDef = class(TioDBConnectionDef)
  protected
    function BuildConnectionInfo: IioConnectionInfo; override;
    function GetConnectionDef: IIoConnectionDef; override;
    procedure InitConnectionDef; override;
  public
    constructor Create(AOwner: TComponent); override;

    function DBBuilder: IioDBBuilderEngine; override;
    // Properties
    property ConnectionDef;
  published
    // Properties
    property AsDefault;
    property AutoCreateDB;
    property CharSet;
    property Collation;
    property Database;
    property DatabaseStdFolder;
    property Password;
    property Persistent;
    property Pooled;
    property Port;
    property Server;
    property UserName;
    property SynchroStrategy_Client;
    // Events
    property OnAfterCreateOrAlterDB;
    property OnBeforeCreateOrAlterDB;
  end;


implementation

uses
  System.IOUtils,
  System.SysUtils,

  iORM.ConnectionContainer,
  iORM,
  iORM.DBBuilder.Factory,
  iORM.DB.ConnectionInfo,
  iORM.DB.Types,
  iORM.PersistenceStrategy.DB,
  iORM.DB.MySql.SqlDataConverter,
  iORM.DBBuilder.SqlGenerator.MySql,
  iORM.DB.MySql.SqlGenerator

  ;


{ TioMySQLConnectionDef }

function TioMySQLConnectionDef.BuildConnectionInfo: IioConnectionInfo;
var
  LConnectionInfo: TioDBConnectionInfo;
begin
  // NB: MySQL doesn't have a dedicated DBBuilder Strategy/DBAnalyzer implementation yet
  //     (auto create/alter DB schema is not available for this connection type).
  LConnectionInfo := TioDBConnectionInfo.Create(
    ConnectionName,
    Persistent,
    TioPersistenceStrategyDB,
    TioSqlDataConverterMySql.Create(QuotedIdentifiers, False, True, CharSet, Collation),
    nil,
    TioSqlGeneratorMySql,
    TioDBBuilderSqlGenMySql,
    nil
  );

  LConnectionInfo.CharSet := CharSet;
  LConnectionInfo.Collation := Collation;
  LConnectionInfo.UserName := UserName;
  LConnectionInfo.Password := Password;
  LConnectionInfo.KeyGenerationTime := kgtAfterInsert;
  LConnectionInfo.NativeDateTime := True;
  LConnectionInfo.NativeBoolean := False;
  LConnectionInfo.QuotedIdentifiers := QuotedIdentifiers;
  LConnectionInfo.Params := ConnectionDef.Params;
  LConnectionInfo.ForceAlterSchemaTables := False;

  Result := LConnectionInfo;
end;

constructor TioMySQLConnectionDef.Create(AOwner: TComponent);
begin
  inherited;
  Port := 3306;
end;

function TioMySQLConnectionDef.DBBuilder: IioDBBuilderEngine;
begin
  inherited
  // Only to elevate the method visibility
end;

function TioMySQLConnectionDef.GetConnectionDef: IIoConnectionDef;
begin
  Result := TioConnectionManager.NewConnectionDef(ConnectionName, Pooled, AsDefault);
end;

procedure TioMySQLConnectionDef.InitConnectionDef;
begin
  inherited;

  // Port
  ConnectionDef.Params.Values['Port'] := Port.ToString;
end;

end.
