unit iORM.DB.ConnectionInfo.Interfaces;

interface

uses
//  System.Classes,
//  iORM.Strategy.Interfaces,
  iORM.ConnectionInfo.Interfaces,
  iORM.DB.Types,
  iORM.DB.Sql.DataConverter.Interfaces,
  iORM.DBBuilder.Strategy.Base,
  iORM.DBBuilder.SqlGenerator.Base,
  iORM.DBBuilder.DBAnalyzer,
  iORM.DB.SQL.Generator.Interfaces

  ;


type
  IioDBConnectionInfo = interface(IioConnectionInfo)
    ['{D2B16BBA-F685-4A53-86C6-478604F9EC2A}']
    function GetAccessLayerID: string;
    function GetCharSet: String;
    function GetCollation: string;
    function GetNativeBoolean: boolean;
    function GetNativeDateTime: boolean;
    function GetKeyGenerationTime: TioKeyGenerationTime;
    function GetQuotedIdentifiers: Boolean;
    function GetForceAlterSchemaTables: boolean;
    function GetDBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef;
    function GetDBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef;
    function GetDBBuilderStrategy: TioDBBuilderStrategyRef;
    function GetSqlDataConverter: IioSqlDataConverter;
    function GetSqlGenerator: TioSqlGeneratorRef;
    procedure SetForceAlterSchemaTables(const Value: boolean);
    property AccessLayerID: string read GetAccessLayerID;
    property CharSet: String read GetCharSet;
    property Collation: String read GetCollation;
    property DBBuilderDBAnalyzer: TioDBBuilderDBAnalyzerRef read GetDBBuilderDBAnalyzer;
    property DBBuilderSqlGenerator: TioDBBuilderSqlGeneratorRef read GetDBBuilderSqlGenerator;
    property DBBuilderStrategy: TioDBBuilderStrategyRef read GetDBBuilderStrategy;
    property ForceAlterSchemaTables: boolean read GetForceAlterSchemaTables write SetForceAlterSchemaTables;
    property KeyGenerationTime: TioKeyGenerationTime read GetKeyGenerationTime;
    property NativeBoolean: boolean read GetNativeBoolean;
    property NativeDateTime: boolean read GetNativeDateTime;
    property QuotedIdentifiers: Boolean read GetQuotedIdentifiers;
    property SQlDataConverter: IioSqlDataConverter read GetSqlDataConverter;
    property SQLGenerator: TioSqlGeneratorRef read GetSqlGenerator;
  end;


implementation

end.
