unit iORM.DB.SQL.DataConverter.Base;

interface

uses
  System.Rtti,

  iORM.DB.Interfaces,
  iORM.Context.Properties.Interfaces,
  iORM.CommonTypes,
  iORM.Context.Interfaces,
  iORM.DB.Query.Interfaces,
  iORM.DB.SQL.DataConverter.Interfaces

  ;

type

  // Classe che si occupa di convertire i dati per la compilazione
  // dell'SQL
  TioSqlDataConverterBase = class(TInterfacedObject, IioSqlDataConverter) //class(TioSqlDataConverter)
  strict private
    FQuotedIdentifiers: boolean;
    FNativeBoolean: boolean;
    FNativeDateTime: boolean;
    FCharSet: string;
    FCollation: string;
    function GetCharSet: string;
    function GetCollation: string;
    function GetNativeBoolean: boolean;
    function GetNativeDateTime: boolean;
    function GetQuotedIdentifiers: boolean;
  strict protected
    property CharSet: string read GetCharSet; // Carlo Marona 2024-02-18
    property Collation: string read GetCollation; // Carlo Marona 2024-02-18
    property NativeNoolean: boolean read GetNativeBoolean; // Carlo Marona 2024-02-18
    property NativeDateTime: boolean read GetNativeDateTime; // Carlo Marona 2024-02-18
    property QuotedIdentifiers: boolean read GetQuotedIdentifiers; // Carlo Marona 2024-02-18
  public
    constructor Create(const QuotedIdentifiers: boolean; const NativeBoolean: boolean; const NativeDateTime: boolean;
      const ACharSet: string; const ACollation: string); reintroduce; virtual;    // Carlo Marona 2024-02-18

    function StringToSQL(const AString: String): String; virtual;
    function FloatToSQL(const AFloat: Extended): String; virtual;
//    function PropertyToFieldType(const AProp:IioContextProperty): String; override;
    function TValueToSql(const AValue: TValue): String; virtual;
    function QueryToTValue(const AQuery: IioQuery; const AProperty: IioProperty): TValue; virtual;
    procedure SetQueryParamByContext(const AQuery: IioQuery; const AProp: IioProperty; const AContext: IioContext); virtual;
    function FieldNameToSqlFieldName(const AFieldName: string): string; virtual;
    function TableNameToSqlTableName(const ATableName: string): string; virtual;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.TypInfo,
  Data.DB,
  FireDac.Stan.Param,

  iORM.Attributes

  ;

{ TioSqlConverterBase }

function TioSqlDataConverterBase.FloatToSQL(const AFloat: Extended): String;
var
  FormatSettings: TFormatSettings;
begin
  FormatSettings := TFormatSettings.Create;
  Result := AFloat.ToString;
  Result := ReplaceText(Result, FormatSettings.ThousandSeparator, #0);
  Result := ReplaceText(Result, FormatSettings.DecimalSeparator, Char('.'));
end;

function TioSqlDataConverterBase.GetCharSet: string;
begin
  Result := FCharSet;
end;

function TioSqlDataConverterBase.GetCollation: string;
begin
  Result := FCollation
end;

function TioSqlDataConverterBase.GetNativeBoolean: boolean;
begin
  Result := FNativeBoolean;
end;

function TioSqlDataConverterBase.GetNativeDateTime: boolean;
begin
  Result := FNativeDateTime;
end;

function TioSqlDataConverterBase.GetQuotedIdentifiers: boolean;
begin
  Result := FQuotedIdentifiers;
end;

//function TioSqlDataConverterBase.PropertyToFieldType(const AProp: IioContextProperty): String;
//begin
//  // According to the RelationType of the property...
//  case AProp.GetRelationType of
//    // Normal property, no relation, field type is by TypeKind of the property itself
//    ioRTNone: begin
//    case AProp.GetRttiType.TypeKind of
//    tkInt64, tkInteger, tkEnumeration: Result := 'INTEGER';
//    tkFloat: Result := 'REAL';
//    tkString, tkUString, tkWChar, tkLString, tkWString, tkChar: Result := 'TEXT';
//    tkClass, tkInterface: Result := 'BLOB';
//    end;
//    end;
//    // If it is an ioRTEmbedded property then the feld type is always BLOB
//    ioRTEmbeddedHasMany, ioRTEmbeddedHasOne: Result := 'BLOB';
//    // If it's a BelongsTo relation property then field type is always INTEGER
//    //  because the ID fields always are INTEGERS values
//    ioRTBelongsTo: Result := 'INTEGER';
//    // Otherwise return NULL field type
//    else Result := 'NULL';
//  end;
//end;

constructor TioSqlDataConverterBase.Create(const QuotedIdentifiers, NativeBoolean, NativeDateTime: boolean; const ACharSet,
  ACollation: string);
begin
  inherited Create;

  FQuotedIdentifiers := QuotedIdentifiers;
  FNativeBoolean := NativeBoolean;
  FNativeDateTime := NativeDateTime;
  FCharSet := ACharSet;
  FCollation := ACollation;
end;

function TioSqlDataConverterBase.FieldNameToSqlFieldName(const AFieldName: string): string;
begin
  Result := AFieldName;
end;

function TioSqlDataConverterBase.TableNameToSqlTableName(const ATableName: string): string;
begin
  Result := ATableName;
end;

function TioSqlDataConverterBase.QueryToTValue(const AQuery: IioQuery; const AProperty: IioProperty): TValue;
begin
  // If the field is null
  // HO levato questo controllo perchè nel caso in cui il campo fosse NULL mi dava un errore
  // 'Invalid Type cast' dovuto al fatto che il TValue da ritornare non veniva
  // valorizzato per niente (nemmeno a NULL)
  // if AQuery.Fields.FieldByName(AProperty.GetSqlFieldAlias).IsNull
  // then Exit;
  // Convert the field value to a TValue by TypeKind
  case AProperty.GetRttiType.TypeKind of
    tkInt64, tkInteger:
      Result := AQuery.Fields.FieldByName(AProperty.GetSqlFieldAlias).AsInteger;
    tkFloat:
      Result := AQuery.Fields.FieldByName(AProperty.GetSqlFieldAlias).AsFloat;
    tkString, tkUString, tkWChar, tkLString, tkWString, tkChar:
      Result := AQuery.Fields.FieldByName(AProperty.GetSqlFieldAlias).AsString;
    tkEnumeration:
      begin
        if AQuery.Fields.FieldByName(AProperty.GetSqlFieldAlias) is TBooleanField then
          Result := TValue.From<Boolean>(AQuery.Fields.FieldByName(AProperty.GetSqlFieldAlias).AsBoolean)
        else
          Result := TValue.FromOrdinal(AProperty.GetRttiType.Handle, // This is the PTypeInfo of the PropertyType
            AQuery.Fields.FieldByName(AProperty.GetSqlFieldAlias).AsInteger // This is the ordinal value
            );
      end;
  end;
end;

procedure TioSqlDataConverterBase.SetQueryParamByContext(const AQuery: IioQuery; const AProp: IioProperty; const AContext: IioContext);
begin
  inherited;
  // If the property is of type TDateTime or TDate or TTime and the value is equal to
  // zero then set che ParamValue to NULL
  if ((AProp.GetTypeInfo = System.TypeInfo(TDateTime)) or (AProp.GetTypeInfo = System.TypeInfo(TDate)) or (AProp.GetTypeInfo = System.TypeInfo(TTime))
    or (AProp.GetTypeInfo = System.TypeInfo(TioObjUpdated)) or (AProp.GetTypeInfo = System.TypeInfo(TioObjCreated))) then
  begin
    if AProp.GetValue(AContext.DataObject).AsExtended = 0 then
      AQuery.ParamByProp_Clear(AProp, TFieldType.ftFloat)
    else
      AQuery.ParamByProp_SetValue(AProp, AProp.GetValue(AContext.DataObject).AsType<TDate>);
  end
  else if AProp.isHasManyChildVirtualProperty then
    AQuery.ParamByProp_SetValue(AProp, AContext.RelationOID)
  else
    AQuery.ParamByProp_SetValue(AProp, AProp.GetValue(AContext.DataObject).AsVariant);

  // ATTENZIONE!!! - Ho modificato il codice come sopra, in pratica facendo in modo che le proprietà di
  // tipo TDateTime, TDate e TTime vengano sempre impostate nel parametro della query sempre come TDate
  // perchè nel progetto Marpimar di Omar e Thomas soccedeva che una propriet di tipo DateTime non veniva
  // persistita bene, in pratica persisteva sempre uno zero. Facendo così invece va bene.
  // Non abbiamo capito il perchè.
  // ==================== OLD CODE =================================
  // // If the property is of type TDateTime or TDate or TTime and the value is equal to
  // //  zero then set che ParamValue to NULL
  // if(   (AProp.GetTypeInfo = System.TypeInfo(TDateTime)) or (AProp.GetTypeInfo = System.TypeInfo(TDate)) or (AProp.GetTypeInfo = System.TypeInfo(TTime))   )
  // and (AProp.GetValue(AContext.DataObject).AsExtended = 0)
  // then
  // begin
  // AQuery.ParamByProp(AProp).Clear;
  // AQuery.ParamByProp(AProp).DataType := TFieldType.ftFloat;
  // end
  // else
  // AQuery.ParamByProp(AProp).Value := AProp.GetValue(AContext.DataObject).AsVariant;
  // ==================== OLD CODE =================================
end;

function TioSqlDataConverterBase.StringToSQL(const AString: String): String;
begin
  Result := QuotedStr(AString);
end;

function TioSqlDataConverterBase.TValueToSql(const AValue: TValue): String;
begin
  inherited;
  // Default
  Result := ''; // Mauri 13/06/20223: Nested where property (prima era 'NULL')
  if AValue.IsEmpty then
    Exit;
  // In base al tipo
  case AValue.TypeInfo.Kind of
    // String
    tkString, tkChar, tkWChar, tkLString, tkWString, tkUString:
      Result := QuotedStr(AValue.ToString);
    // Integer
    tkInteger, tkInt64:
      Result := AValue.ToString;
    // Enumerated (boolean also)
    tkEnumeration:
      Result := AValue.AsOrdinal.ToString;
    // Se Float cerca di capire se è una data o similare, devo fare
    // così perchè i TValue le date le esprimono come Float.
    tkFloat:
      begin
        if (AValue.TypeInfo = System.TypeInfo(TDateTime)) or (AValue.TypeInfo = System.TypeInfo(TioObjUpdated)) or (AValue.TypeInfo = System.TypeInfo(TioObjCreated)) then
          Result := Self.FloatToSQL(AValue.AsExtended)
        else
          Result := Self.FloatToSQL(AValue.AsExtended);
      end;
  end;
  {
    NB: Tipi non ancora mappati
    TTypeKind = (tkUnknown, tkSet, tkClass, tkMethod,
    tkVariant, tkArray, tkRecord, tkInterface, tkDynArray,
    tkClassRef, tkPointer, tkProcedure);
  }
end;

end.
