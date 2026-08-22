unit iORM.DB.ConnectionInfo;

interface

uses
  System.Classes,

  iORM.PersistenceStrategy.Interfaces,
  iORM.ConnectionInfo,
  iORM.DB.Types,
  iORM.DB.ConnectionInfo.Interfaces,
  iORM.DB.SQL.DataConverter.Interfaces,
  iORM.DBBuilder.SqlGenerator.Base,
  iORM.DBBuilder.Strategy.Base,
  iORM.DBBuilder.DBAnalyzer,
  iORM.DB.SQL.Generator.Interfaces

  ;

type
  TioDBConnectionInfo = class(TioConnectionInfo, IioDBConnectionInfo)
  private
    FAccessLayerID: string;
    FKeyGenerationTime: TioKeyGenerationTime;
    FCharSet: string;
    FCollation: String;
    FQuotedIdentifiers: Boolean;
    FNativeBoolean: boolean;
    FNativeDateTime: boolean;
    FForceAlterSchemaTables: boolean;
    FDBBuilderStrategy: TioDBBuilderStrategyRef;
    FDBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef;
    FSqlDataConverter: IioSqlDataConverter;
    FSqlGenerator: TioSqlGeneratorRef;
    FDBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef;
    function GetAccessLayerID: string;
    procedure SetAccessLayerID(const Value: string);
    function GetKeyGenerationTime: TioKeyGenerationTime;
    function GetCollation: String;
    function GetQuotedIdentifiers: Boolean;
    function GetCharSet: string;
    function GetNativeBoolean: boolean;
    function GetNativeDateTime: boolean;
    procedure SetCharSet(const Value: string);
    procedure SetCollation(const Value: String);
    procedure SetKeyGenerationTime(const Value: TioKeyGenerationTime);
    procedure SetNativeBoolean(const Value: boolean);
    procedure SetNativeDateTime(const Value: boolean);
    procedure SetQuotedIdentifiers(const Value: Boolean);
    function GetForceAlterSchemaTables: boolean;
    procedure SetForceAlterSchemaTables(const Value: boolean);
    function GetDBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef;
    function GetDBBuilderStrategy: TioDBBuilderStrategyRef;
    function GetSqlDataConverter: IioSqlDataConverter;
    function GetSqlGenerator: TioSqlGeneratorRef;
    function GetDBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef;
  public
    constructor Create(const AConnectionName: String; const APersistent: Boolean; const AStrategy: TioPersistenceStrategyRef;
      const ASqlDataConverter: IioSqlDataConverter; const ADBBuilderStrategy: TioDBBuilderStrategyRef;
      const ASqlGenerator: TioSqlGeneratorRef; const ADBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef;
      const ADBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef); reintroduce;

    property AccessLayerID: string read GetAccessLayerID write SetAccessLayerID;
    property CharSet: string read GetCharSet write SetCharSet;
    property Collation: String read GetCollation write SetCollation;
    property DBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef read GetDBBuilderDBAnalyzer;
    property DBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef read GetDBBuilderSqlGenerator;
    property DBBuilderStrategy: TioDBBuilderStrategyRef read GetDBBuilderStrategy;
    property ForceAlterSchemaTables: boolean read GetForceAlterSchemaTables write SetForceAlterSchemaTables;
    property KeyGenerationTime: TioKeyGenerationTime read GetKeyGenerationTime write SetKeyGenerationTime;
    property NativeBoolean: boolean read GetNativeBoolean write SetNativeBoolean;
    property NativeDateTime: boolean read GetNativeDateTime write SetNativeDateTime;
    property QuotedIdentifiers: Boolean read GetQuotedIdentifiers write SetQuotedIdentifiers;
    property SQlDataConverter: IioSqlDataConverter read GetSqlDataConverter;
    property SqlGenerator: TioSqlGeneratorRef read GetSqlGenerator;
  end;




implementation



{ TioDBConnectionInfo }

constructor TioDBConnectionInfo.Create(const AConnectionName: String; const APersistent: Boolean; const AStrategy: TioPersistenceStrategyRef;
  const ASqlDataConverter: IioSqlDataConverter; const ADBBuilderStrategy: TioDBBuilderStrategyRef;
  const ASqlGenerator: TioSqlGeneratorRef; const ADBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef;
  const ADBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef);
begin
  inherited Create(AConnectionName, APersistent, AStrategy);

  FSqlDataConverter := ASqlDataConverter;
  FDBBuilderStrategy := ADBBuilderStrategy;
  FSqlGenerator := ASqlGenerator;
  FDBBuilderSqlGenerator := ADBBuilderSqlGenerator;
  FDBBuilderDBAnalyzer := ADBBuilderDBAnalyzer;
end;

function TioDBConnectionInfo.GetAccessLayerID: string;
begin
  Result := FAccessLayerID;
end;

function TioDBConnectionInfo.GetDBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef;
begin
  Result := FDBBuilderDBAnalyzer;
end;

function TioDBConnectionInfo.GetCharSet: string;
begin
  Result := FCharSet;
end;

function TioDBConnectionInfo.GetCollation: String;
begin
  Result := FCollation;
end;

function TioDBConnectionInfo.GetDBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef;
begin
  Result := FDBBuilderSqlGenerator;
end;

function TioDBConnectionInfo.GetDBBuilderStrategy: TioDBBuilderStrategyRef;
begin
  Result := FDBBuilderStrategy;
end;

function TioDBConnectionInfo.GetForceAlterSchemaTables: boolean;
begin
  Result := FForceAlterSchemaTables;
end;

function TioDBConnectionInfo.GetKeyGenerationTime: TioKeyGenerationTime;
begin
  Result := FKeyGenerationTime;
end;

function TioDBConnectionInfo.GetNativeBoolean: boolean;
begin
  Result := FNativeBoolean;
end;

function TioDBConnectionInfo.GetNativeDateTime: boolean;
begin
  Result := FNativeDateTime;
end;

function TioDBConnectionInfo.GetQuotedIdentifiers: Boolean;
begin
  Result := FQuotedIdentifiers;
end;

function TioDBConnectionInfo.GetSqlDataConverter: IioSqlDataConverter;
begin
  Result := FSqlDataConverter;
end;

function TioDBConnectionInfo.GetSqlGenerator: TioSqlGeneratorRef;
begin
  Result := FSqlGenerator;
end;

procedure TioDBConnectionInfo.SetAccessLayerID(const Value: string);
begin
  FAccessLayerID := Value;
end;

procedure TioDBConnectionInfo.SetCharSet(const Value: string);
begin
  FCharSet := Value;
end;

procedure TioDBConnectionInfo.SetCollation(const Value: String);
begin
  FCollation := Value;
end;

procedure TioDBConnectionInfo.SetForceAlterSchemaTables(const Value: boolean);
begin
  FForceAlterSchemaTables := Value;
end;

procedure TioDBConnectionInfo.SetKeyGenerationTime(const Value: TioKeyGenerationTime);
begin
  FKeyGenerationTime := Value;
end;

procedure TioDBConnectionInfo.SetNativeBoolean(const Value: boolean);
begin
  FNativeBoolean := Value;
end;

procedure TioDBConnectionInfo.SetNativeDateTime(const Value: boolean);
begin
  FNativeDateTime := Value;
end;

procedure TioDBConnectionInfo.SetQuotedIdentifiers(const Value: Boolean);
begin
  FQuotedIdentifiers := Value;
end;

//procedure TioDBConnectionInfo.SetSqlGenerator(const Value: TioSchemaBuilderRef);
//begin
//
//end;



end.
