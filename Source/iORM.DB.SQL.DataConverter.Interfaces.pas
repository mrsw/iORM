unit iORM.DB.SQL.DataConverter.Interfaces;

interface

uses
  System.Rtti,
  iORM.Context.Properties.Interfaces,
  iORM.Context.Interfaces,
  iORM.DB.Query.Interfaces

  ;



type
//  TioSqlDataConverterRef = class of TioSqlDataConverterBase;

  IioSqlDataConverter = interface
    ['{DBE81942-BD73-44F6-AC0F-BB34C83AFD7F}']

    function GetCharSet: string;
    function GetCollation: string;
    function GetNativeBoolean: boolean;
    function GetNativeDateTime: boolean;
    function GetQuotedIdentifiers: boolean;
    function StringToSQL(const AString: String): String;
    function FloatToSQL(const AFloat: Extended): String;
//    function PropertyToFieldType(const AProp: IioProperty): String;
    function TValueToSql(const AValue: TValue): String;
    function QueryToTValue(const AQuery: IioQuery; const AProperty: IioProperty): TValue;
    procedure SetQueryParamByContext(const AQuery: IioQuery; const AProp: IioProperty; const AContext: IioContext);
    function FieldNameToSqlFieldName(const AFieldName: string): string;
    function TableNameToSqlTableName(const ATableName: string): string;

    property CharSet: string read GetCharSet; // Carlo Marona 2024-02-18
    property Collation: string read GetCollation; // Carlo Marona 2024-02-18
    property NativeNoolean: boolean read GetNativeBoolean; // Carlo Marona 2024-02-18
    property NativeDateTime: boolean read GetNativeDateTime; // Carlo Marona 2024-02-18
    property QuotedIdentifiers: boolean read GetQuotedIdentifiers; // Carlo Marona 2024-02-18
  end;


implementation

end.
