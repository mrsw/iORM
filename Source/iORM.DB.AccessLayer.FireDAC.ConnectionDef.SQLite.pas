unit iORM.DB.AccessLayer.FireDAC.ConnectionDef.SQLite;

interface

uses
  System.Classes,

  iORM.CommonTypes,
  iORM.ConnectionInfo.Interfaces,
  iORM.DB.Interfaces,
  iORM.DB.ConnectionDef,
  iORM.DB.AccessLayer.FireDAC.ConnectionDef,
  iORM.DB.AccessLayer.FireDAC.ConnectionDef.Interfaces,
  iORM.DBBuilder.Interfaces

  ;

type
  // Class for SQLite connection
  TioFireDACSQLiteConnectionDef = class(TioFireDACConnectionDef)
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
    property Collation;
    property Database;
    property DatabaseStdFolder;
    property Encrypt;
    property NewPassword;
    property Password;
    property Persistent;
    property Pooled;
    property QuotedIdentifiers default False;
    property SynchroStrategy_Client;
    // Events
    property OnAfterCreateOrAlterDB;
    property OnBeforeCreateOrAlterDB;
  end;

implementation

uses
  System.IOUtils,
  System.SysUtils,

  iORM,
  iORM.DB.AccessLayer.FireDAC.ConnectionDefs,
  iORM.PersistenceStrategy.DB,
  iORM.DB.Types,
  iORM.DB.ConnectionInfo,
  iORM.DB.SqLite.SqlDataConverter,
  iORM.DBBuilder.Factory,
  iORM.DBBuilder.Strategy.SqLite,
  iORM.DBBuilder.SqlGenerator.SqLite,
  iORM.DBBuilder.DBAnalyzer.SqLite,
  iORM.DB.SqLite.SqlGenerator

  ;

{ TioFireDACSQLiteConnectionDef }

function TioFireDACSQLiteConnectionDef.BuildConnectionInfo: IioConnectionInfo;
var
  LConnectionInfo: TioDBConnectionInfo;
begin
  LConnectionInfo := TioDBConnectionInfo.Create(
    ConnectionName,
    Persistent,
    TioPersistenceStrategyDB,
    TioSqlDataConverterSqLite.Create(QuotedIdentifiers, False, False, CharSet, Collation),
    TioDBBuilderStrategySqLite,
    TioSqlGeneratorSqLite,
    TioDBBuilderSqlGenSQLite,
    TioDBBuilderDBAnalyzerSqLite
  );

  LConnectionInfo.CharSet := CharSet;
  LConnectionInfo.Collation := Collation;
  LConnectionInfo.UserName := UserName;
  LConnectionInfo.Password := Password;
  LConnectionInfo.KeyGenerationTime := kgtAfterInsert;
  LConnectionInfo.NativeDateTime := False;
  LConnectionInfo.NativeBoolean := False;
  LConnectionInfo.QuotedIdentifiers := QuotedIdentifiers;
  LConnectionInfo.Params := ConnectionDef.Params;
  LConnectionInfo.ForceAlterSchemaTables := True;
  LConnectionInfo.AccessLayerID := GetAccessLayerID;

  Result := LConnectionInfo;
end;

constructor TioFireDACSQLiteConnectionDef.Create(AOwner: TComponent);
begin
  inherited;

  QuotedIdentifiers := False;
end;

function TioFireDACSQLiteConnectionDef.DBBuilder: IioDBBuilderEngine;
begin
  inherited
  // Only to elevate the method visibility
end;

function TioFireDACSQLiteConnectionDef.GetConnectionDef: IIoConnectionDef;
begin
  Result := TioFireDACConnectionDefs.NewConnectionDef(ConnectionName, Pooled);
end;

procedure TioFireDACSQLiteConnectionDef.InitConnectionDef;
begin
  inherited;

  ConnectionDef.Params.DriverID := 'SQLite';
  ConnectionDef.Params.Database := GetFullPathDatabase;
  ConnectionDef.Params.Values['FailIfMissing'] := 'False';

  // Encript
  if not Encrypt.IsEmpty then
    ConnectionDef.Params.Values['Encrypt'] := Encrypt;
  // NewPassword
  if not NewPassword.IsEmpty then
    ConnectionDef.Params.NewPassword := NewPassword;
  // Password
  if not Password.IsEmpty then
    ConnectionDef.Params.Password := Password;
end;

end.
