unit iORM.DB.AccessLayer.FireDAC.ConnectionDef.Firebird;

interface

uses
  System.Classes,
  iORM.DB.Interfaces,
  iORM.CommonTypes,
  iORM.DBBuilder.Interfaces,
  iORM.DB.ConnectionDef,
  iORM.DB.AccessLayer.FireDAC.ConnectionDef,
  iORM.ConnectionInfo.Interfaces,
  iORM.DB.AccessLayer.FireDAC.ConnectionDef.Interfaces

  ;


type
  // Class for Firebird connection
  TioFireDACFirebirdConnectionDef = class(TioFireDACConnectionDef)
  strict private
    FSQLDialect: TioSQLDialect;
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
    property OSAuthent;
    property Password;
    property Persistent;
    property Pooled;
    property Port default 3050;
    property Protocol;
    property QuotedIdentifiers default True;
    property Server;
    property SQLDialect: TioSQLDialect read FSQLDialect write FSQLDialect;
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

  iORM,
  iORM.PersistenceStrategy.DB,
  iORM.DB.AccessLayer.FireDAC.ConnectionDefs,
  iORM.DB.Types,
  iORM.DB.ConnectionInfo,
  iORM.DB.Firebird.SqlDataConverter,
  iORM.DBBuilder.Factory,
  iORM.DBBuilder.SqlGenerator.Firebird,
  iORM.DBBuilder.Strategy.Firebird,
  iORM.DBBuilder.DBAnalyzer.Firebird,
  iORM.DB.Firebird.SqlGenerator

  ;

{ TioFireDACFirebirdConnectionDef }

function TioFireDACFirebirdConnectionDef.BuildConnectionInfo: IioConnectionInfo;
var
  LConnectionInfo: TioDBConnectionInfo;
begin
  LConnectionInfo := TioDBConnectionInfo.Create(
    ConnectionName,
    Persistent,
    TioPersistenceStrategyDB,
    TioSqlDataConverterFirebird.Create(QuotedIdentifiers, False, True, CharSet, Collation),
    TioDBBuilderStrategyFirebird,
    TioSqlGeneratorFirebird,
    TioDBBuilderSqlGenFirebird,
    TioDBBuilderDBAnalyzerFirebird
  );

  LConnectionInfo.CharSet := CharSet;
  LConnectionInfo.Collation := Collation;
  LConnectionInfo.UserName := UserName;
  LConnectionInfo.Password := Password;
  LConnectionInfo.KeyGenerationTime := kgtBeforeInsert;
  LConnectionInfo.NativeDateTime := True;
  LConnectionInfo.NativeBoolean := False;
  LConnectionInfo.QuotedIdentifiers := QuotedIdentifiers;
  LConnectionInfo.Params := ConnectionDef.Params;
  LConnectionInfo.AccessLayerID := GetAccessLayerID;

  Result := LConnectionInfo;
end;

constructor TioFireDACFirebirdConnectionDef.Create(AOwner: TComponent);
begin
  inherited;
  FSQLDialect := TioSQLDialect.sqlDialect3;
  QuotedIdentifiers := True;
  Port := 3050;
end;

function TioFireDACFirebirdConnectionDef.DBBuilder: IioDBBuilderEngine;
begin
  inherited
  // Only to elevate the method visibility
end;

function TioFireDACFirebirdConnectionDef.GetConnectionDef: IIoConnectionDef;
begin
//  Result := TioConnectionManager.NewFirebirdConnectionDef(Server, GetFullPathDatabase, UserName, Password, CharSet,
//    AsDefault, Persistent, Pooled, Name);
  Result := TioFireDACConnectionDefs.NewConnectionDef(ConnectionName, Pooled);
end;

procedure TioFireDACFirebirdConnectionDef.InitConnectionDef;
var
  LFullDBName: string;
begin
  // Connection def was created in ancestor method
  inherited;

  ConnectionDef.Params.DriverID := 'FB';
  ConnectionDef.Params.Values['Server'] := Server;

  LFullDBName := GetFullPathDatabase;
  ConnectionDef.Params.Database := LFullDBName;

  ConnectionDef.Params.UserName := UserName;
  ConnectionDef.Params.Password := Password;
  ConnectionDef.Params.Values['Protocol'] := 'TCPIP';

  if CharSet <> '' then
    ConnectionDef.Params.Values['CharacterSet'] := CharSet;

  // OSAuthent
  case OSAuthent of
    TioOSAuthent.oaNo:
      ConnectionDef.Params.Values['OSAuthent'] := 'No';
    TioOSAuthent.oaYes:
      ConnectionDef.Params.Values['OSAuthent'] := 'Yes';
  end;
  // Port
  ConnectionDef.Params.Values['Port'] := Port.ToString;
  // Protocol
  case Protocol of
    TioProtocol.pTCPIP:
      ConnectionDef.Params.Values['Protocol'] := 'TCPIP';
    TioProtocol.pLocal:
      ConnectionDef.Params.Values['Protocol'] := 'Local';
    TioProtocol.pNetBEUI:
      ConnectionDef.Params.Values['Protocol'] := 'NetBEUI';
    TioProtocol.pSPX:
      ConnectionDef.Params.Values['Protocol'] := 'SPX';
  end;
  // SQL dialect
  case SQLDialect of
    TioSQLDialect.sqlDialect3:
      ConnectionDef.Params.Values['SQLDialect'] := '3';
    TioSQLDialect.sqlDialect2:
      ConnectionDef.Params.Values['SQLDialect'] := '2';
    TioSQLDialect.sqlDialect1:
      ConnectionDef.Params.Values['SQLDialect'] := '1';
  end;
  // OpenMode
  if AutoCreateDB.Enabled then
    ConnectionDef.Params.Values['OpenMode'] := 'OpenOrCreate'
  else
    ConnectionDef.Params.Values['OpenMode'] := 'Open';
end;

end.
