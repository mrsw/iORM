{
  ****************************************************************************
  *                                                                          *
  *           iORM - (interfaced ORM)                                        *
  *                                                                          *
  *           Copyright (C) 2015-2023 Maurizio Del Magno                     *
  *                                                                          *
  *           mauriziodm@levantesw.it                                        *
  *           mauriziodelmagno@gmail.com                                     *
  *           https://github.com/mauriziodm/iORM.git                         *
  *                                                                          *
  ****************************************************************************
  *                                                                          *
  * This file is part of iORM (Interfaced Object Relational Mapper).         *
  *                                                                          *
  * Licensed under the GNU Lesser General Public License, Version 3;         *
  *  you may not use this file except in compliance with the License.        *
  *                                                                          *
  * iORM is free software: you can redistribute it and/or modify             *
  * it under the terms of the GNU Lesser General Public License as published *
  * by the Free Software Foundation, either version 3 of the License, or     *
  * (at your option) any later version.                                      *
  *                                                                          *
  * iORM is distributed in the hope that it will be useful,                  *
  * but WITHOUT ANY WARRANTY; without even the implied warranty of           *
  * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the            *
  * GNU Lesser General Public License for more details.                      *
  *                                                                          *
  * You should have received a copy of the GNU Lesser General Public License *
  * along with iORM.  If not, see <http://www.gnu.org/licenses/>.            *
  *                                                                          *
  ****************************************************************************
}
unit iORM.DB.Connection;

interface
{$I ioGlobalDef.inc}   // iORM global definitions

uses
  FireDAC.Stan.Def,
  FireDAC.Phys.SQLite,
  FireDAC.Phys.SQLiteWrapper.Stat,
  FireDAC.Phys.FB,
  FireDAC.Stan.ExprFuncs,
  FireDAC.Stan.Intf,
  FireDAC.Phys,
  FireDAC.DApt,
  FireDAC.UI.Intf,
{$IFDEF CONSOLE}  // Non più necessaria???
  FireDAC.ConsoleUI.Wait,
{$ENDIF}
  FireDAC.Stan.Async,
  FireDAC.Comp.UI,

  iORM.DB.Interfaces,
  iORM.Connection,
  iORM.DB.ConnectionInfo.Interfaces,
  iORM.DB.Connection.Interfaces,
  iORM.DB.QueryContainer.Interfaces
  ;


type
  // This is the specialized class for DB connections
  TioConnectionDB = class(TioConnectionBase, IioConnectionDB, IioQueryContainer, IioDBConnectionInfo)
  strict private
    FConnection: TioInternalSqlConnection;
    FFDGUIxWaitCursor: TFDGUIxWaitCursor;
    FQueryContainer: IioQueryContainer;
    FTransactionTimestamp: TDateTime;
    function GetCurrentTimeStamp: TDateTime;
  strict protected
    procedure DoStartTransaction; override;
    procedure DoCommitTransaction; override;
    procedure DoRollbackTransaction; override;
  public
    constructor Create(const AConnection: TioInternalSqlConnection; const AQueryContainer:IioQueryContainer; const AConnectionInfo: IioDBConnectionInfo);
    destructor Destroy; override;
    procedure LastTransactionTimestampReset;
    function LastTransactionTimestamp: TDateTime;
//    function TryGetQuery(AQueryIdentity:String; out ResultQuery:IioQuery): Boolean;
//    procedure AddQuery(AQueryIdentity:String; AQuery:IioQuery);
//    procedure CleanQueryConnectionsRef;
//    function AsDBConnection: IioConnectionDB; override;
    function GetQueryContainer: IioQueryContainer;
    function GetConnection: TioInternalSqlConnection;
    function GetDBConnectionInfo: IioDBConnectionInfo;
    function InTransaction: Boolean; override;
    procedure CleanQueryConnectionsRef;

    property GetConnectionInfo: IioDBConnectionInfo read GetDBConnectionInfo implements IioDBConnectionInfo;
    property QueryContainer: IioQueryContainer read GetQueryContainer implements IioQueryContainer;
  end;

implementation

uses
  System.SysUtils,
  System.DateUtils,

  iORM.DB.Factory,
  iORM.Exceptions,
  iORM.DB.Query.Interfaces

  ;

//{ TioConnectionSqLite }
//
//function TioConnectionBase.AsDBConnection: IioConnectionDB;
//begin
//  if not Self.IsDBConnection then
//    raise EioException.Create(Self.ClassName + '.AsDBConnection: Operation not allowed by this connection type.');
//end;
//
//function TioConnectionBase.AsHttpConnection: IioConnectionHttp;
//begin
//  if not Self.IsHttpConnection then
//    raise EioException.Create(Self.ClassName + '.AsHttpConnection: Operation not allowed by this connection type.');
//end;
//
//procedure TioConnectionBase.Commit;
//begin
//  inherited;
//  Dec(FTransactionCounter);
//  if FTransactionCounter > 0 then Exit;
//  DoCommitTransaction;
//  // Free connection if needed (if not persistent)
//  if not FConnectionInfo.Persistent then
//    TioDBFactory.ConnectionContainer.FreeConnection(Self);
//end;
//
//constructor TioConnectionBase.Create(const AConnectionInfo: IioConnectionInfo);
//begin
//  inherited Create;
//  FConnectionInfo := AConnectionInfo;
//  FTransactionCounter := 0;
//end;
//
//function TioConnectionBase.GetConnectionInfo: IioConnectionInfo;
//begin
//  Result := FConnectionInfo;
//end;
//
//function TioConnectionBase.IsDBConnection: Boolean;
//begin
//  Result := Supports(FConnectionInfo, IioDBConnectionInfo); // (FConnectionInfo.ConnectionType <> TioConnectionType.ctHTML);
//end;
//
//function TioConnectionBase.IsHttpConnection: Boolean;
//begin
//  Result := Supports(FConnectionInfo, IioHTTPConnectionInfo); // (FConnectionInfo.ConnectionType = TioConnectionType.ctHTML);
//end;
//
//procedure TioConnectionBase.Rollback;
//begin
//  DoRollbackTransaction;
//  FTransactionCounter := 0;
//  // Free connection if needed (if not persistent)
//  if not FConnectionInfo.Persistent then
//    TioDBFactory.ConnectionContainer.FreeConnection(Self);
//end;
//
//procedure TioConnectionBase.StartTransaction;
//begin
//  inherited;
//  if FTransactionCounter <= 0 then
//  begin
//    DoStartTransaction;
//    FTransactionCounter := 0;
//  end;
//  inc(FTransactionCounter);
//end;

{ TioConnectionDB }

//function TioConnectionDB.AsDBConnection: IioConnectionDB;
//begin
//  inherited;
//  Result := Self;
//end;

//procedure TioConnectionDB.AddQuery(AQueryIdentity: String; AQuery: IioQuery);
//begin
//  FQueryContainer.AddQuery(AQueryIdentity, AQuery);
//end;
//
//procedure TioConnectionDB.CleanQueryConnectionsRef;
//begin
//  FQueryContainer.CleanQueryConnectionsRef;
//end;

procedure TioConnectionDB.CleanQueryConnectionsRef;
begin
  FQueryContainer.CleanQueryConnectionsRef;
end;

constructor TioConnectionDB.Create(const AConnection: TioInternalSqlConnection;
  const AQueryContainer: IioQueryContainer;
  const AConnectionInfo: IioDBConnectionInfo);
begin
  inherited Create(AConnectionInfo);
  FFDGUIxWaitCursor := TFDGUIxWaitCursor.Create(nil);

{$IFDEF CONSOLE}
  FFDGUIxWaitCursor.Provider := 'Console';
{$ELSE}
  {$IFDEF ioVCL}
    FFDGUIxWaitCursor.Provider := 'Forms';
  {$ELSE}
    FFDGUIxWaitCursor.Provider := 'FMX';
  {$ENDIF}
{$ENDIF}

  FConnection := AConnection;
  FQueryContainer := AQueryContainer;
  LastTransactionTimestampReset;
end;

destructor TioConnectionDB.Destroy;
begin
  FConnection.Free;
  FFDGUIxWaitCursor.Free;
  inherited;
end;

procedure TioConnectionDB.DoCommitTransaction;
begin
  inherited;
  FConnection.Commit;
end;

procedure TioConnectionDB.DoRollbackTransaction;
begin
  inherited;
  FConnection.Rollback;
end;

procedure TioConnectionDB.DoStartTransaction;
begin
  inherited;
  FConnection.StartTransaction;
  LastTransactionTimestampReset;
end;

function TioConnectionDB.GetConnection: TioInternalSqlConnection;
begin
  Result := FConnection;
end;

function TioConnectionDB.InTransaction: Boolean;
begin
  inherited;
  Result := FConnection.InTransaction;
end;

function TioConnectionDB.GetQueryContainer: IioQueryContainer;
begin
  Result := FQueryContainer;
end;

//function TioConnectionDB.TryGetQuery(AQueryIdentity: String; out ResultQuery: IioQuery): Boolean;
//begin
//  Result := FQueryContainer.TryGetQuery(AQueryIdentity, ResultQuery);
//end;

function TioConnectionDB.GetCurrentTimeStamp: TDateTime;
var
  LQuery: IioQuery;
  function ISO8601DateTimeToDateTime(const AStrDateTime: String): TDateTime;
  var
    LFormatSettings: TFormatSettings;
  begin
    LFormatSettings := TFormatSettings.Create;
    LFormatSettings.DateSeparator := '-';
    LFormatSettings.ShortDateFormat := 'yyyy-MM-dd';
    LFormatSettings.TimeSeparator := ':';
    LFormatSettings.ShortTimeFormat := 'hh:mm';
    LFormatSettings.LongTimeFormat := 'hh:mm:ss.zzz';
    Result := StrToDateTime(AStrDateTime, LFormatSettings);
  end;
begin
  LQuery := TioDBFactory.QueryEngine.GetQueryCurrentTimestamp(FConnection.ConnectionDefName);
  LQuery.Open;
  try
    // NB: SQLite ritorna i current_timestamp come una stringa che poi va convertita in
    //      TDateTime, invece per gli altri DB non c'è bisogno di questa conversione.
    if not (GetConnectionInfo as IioDBConnectionInfo).NativeDateTime then
      Result := ISO8601DateTimeToDateTime(LQuery.Fields[0].AsString)
    else
      Result := LQuery.Fields[0].AsDateTime;
  finally
    LQuery.Close;
  end;
end;

function TioConnectionDB.GetDBConnectionInfo: IioDBConnectionInfo;
begin
  Result := inherited GetConnectionInfo as IioDBConnectionInfo;
end;

function TioConnectionDB.LastTransactionTimestamp: TDateTime;
begin
  if FTransactionTimestamp = TRANSACTION_TIMESTAMP_NULL then
    FTransactionTimestamp := GetCurrentTimeStamp;
  Result := FTransactionTimestamp;
end;

procedure TioConnectionDB.LastTransactionTimestampReset;
begin
  FTransactionTimestamp := TRANSACTION_TIMESTAMP_NULL;
end;

end.


