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
unit iORM.DB.AccessLayer.FireDAC;

interface

uses
  System.Classes,

  iORM.Connection.Interfaces,
  iORM.DB.Connection.Interfaces,
  iORM.DB.Query.Interfaces,
  iORM.DB.Script.Interfaces,
  iORM.DB.AccessLayer.Interfaces

  ;

type

  TioFireDACAccessLayer = class(TInterfacedObject, IioDBAccessLayer)
  public
    function NewConnection(const AConnectionName: string): IioConnectionDB;
    function NewProbeConnection(const AConnectionName: string): IioConnectionDB;
    function NewQuery(const AConnection: IioConnectionDB): IioQuery;
    function NewScript(const AConnection: IioConnection; const AScript: TStrings): IioScript;
  end;

implementation

uses
  System.SysUtils,
  FireDAC.Stan.Def,
  FireDAC.Phys.SQLite,
  FireDAC.Phys.SQLiteWrapper.Stat,
  FireDAC.Phys.FB,
  FireDAC.Stan.ExprFuncs,
  FireDAC.Phys,
  FireDAC.DApt,
  FireDAC.UI.Intf,
{$IFDEF CONSOLE}
  FireDAC.ConsoleUI.Wait,
{$ENDIF}
  FireDAC.Stan.Async,
  iORM.DB.Interfaces,
  iORM.ConnectionContainer,
  iORM.DB.AccessLayer.FireDAC.Connection,
  iORM.DB.QueryContainer,
  iORM.DB.AccessLayer.FireDAC.Query,
  iORM.DB.AccessLayer.FireDAC.Script,
  iORM.DB.AccessLayer.FireDAC.Connection.Firebird,
  iORM.DB.AccessLayer.FireDAC.Connection.SQLite,
  iORM.DB.AccessLayer.FireDAC.ConnectionDefs,
  iORM.Exceptions,
  iORM.AccessLayer
{$IFDEF MSWINDOWS}
  , FireDAC.Stan.Intf,
  iORM.DB.AccessLayer.FireDAC.ConnectionMonitor
{$ENDIF}

  ;

{ TioFireDACAccessLayer }

function TioFireDACAccessLayer.NewConnection(const AConnectionName: string): IioConnectionDB;
var
  LInternalConnection: TioInternalSqlConnection;
begin
  // Create the internal connection
  LInternalConnection := TioInternalSqlConnection.Create(nil);
  // Load and set the connection parameters (from the connection manager)
  LInternalConnection.ConnectionDefName := AConnectionName;
  // Disable Firedac MACRO
  LInternalConnection.ResourceOptions.MacroCreate := False;
  LInternalConnection.ResourceOptions.MacroExpand := False;
  // Set the monitor mode for the connection
{$IFDEF MSWINDOWS}
  case TioConnectionMonitor.mode of
    mmDisabled:
      LInternalConnection.Params.MonitorBy := mbNone;
    mmRemote:
      LInternalConnection.Params.MonitorBy := mbRemote;
    mmFlatFile:
      LInternalConnection.Params.MonitorBy := mbFlatFile;
  end;
{$ENDIF}
  // Open the connection
  LInternalConnection.Open;
  // Create the ioConnection and his QueryContainer and return it
  Result := TioFireDACConnectionDB.Create(LInternalConnection, TioQueryContainer.Create, TioConnectionManager.GetDBConnectionInfo(AConnectionName));
end;

function TioFireDACAccessLayer.NewProbeConnection(const AConnectionName: string): IioConnectionDB;
var
  LInternalConnection: TioInternalSqlConnection;
  LDriverID: string;
begin
  // Create the internal connection (NOT opened here - DatabaseExists/CreateDatabase
  // perform the guarded open themselves)
  LInternalConnection := TioInternalSqlConnection.Create(nil);
  LInternalConnection.ConnectionDefName := AConnectionName;
  LInternalConnection.ResourceOptions.MacroCreate := False;
  LInternalConnection.ResourceOptions.MacroExpand := False;

  LDriverID := TioFireDACConnectionDefs.GetConnectionDefByName(AConnectionName).Params.DriverID;

  if SameText(LDriverID, 'FB') then
    Result := TioFireDACFirebirdConnection.Create(LInternalConnection, TioQueryContainer.Create, TioConnectionManager.GetDBConnectionInfo(AConnectionName))
  else if SameText(LDriverID, 'SQLite') then
    Result := TioFireDACSQLiteConnection.Create(LInternalConnection, TioQueryContainer.Create, TioConnectionManager.GetDBConnectionInfo(AConnectionName))
  else
    raise EioGenericException.Create(ClassName, 'NewProbeConnection', Format('DatabaseExists/CreateDatabase not supported for driver "%s".', [LDriverID]));
end;

function TioFireDACAccessLayer.NewQuery(const AConnection: IioConnectionDB): IioQuery;
begin
  Result := TioFDQuery.Create(AConnection);
end;

function TioFireDACAccessLayer.NewScript(const AConnection: IioConnection; const AScript: TStrings): IioScript;
begin
  Result := TioFireDACScript.Create(AConnection, AScript);
end;

var
  GFireDACAccessLayer: IioDBAccessLayer;

initialization

GFireDACAccessLayer := TioFireDACAccessLayer.Create;
TioAccessLayerRegistry.RegisterAccessLayer('FireDAC', GFireDACAccessLayer);

end.
