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
unit iORM.Strategy.Interfaces;

interface

  // NB: Interfaces declared here are moved into iORM.DB.Interfaces to avoid
  //      circular unit reference error

uses
  System.Classes,
  System.Rtti,
  System.JSON,
//  Data.DB,
//  FireDAC.Comp.Client,
//  FireDAC.Stan.Param,
//  FireDAC.Stan.Intf,
  FireDAC.Comp.DataSet,
//  iORM.Context.Properties.Interfaces,
//  iORM.Context.Interfaces,
//  iORM.Context.Table.Interfaces,
//  iORM.Interfaces,
//  iORM.CommonTypes,
  iORM.Where.Interfaces,
  iORM.LiveBindings.BSPersistence,
//  iORM.Where.SqlItems.Interfaces,
//  iORM.Context.Map.Interfaces,
//  iORM.DB.Interfaces
  iORM.DB.SQL.Destination.Interfaces
  ;


type
  // Strategy class reference
  TioStrategyRef = class of TioStrategyIntf;

  // Base class for strategy (Static class as an interface)
  // Note: {$DEFINE ioStrategyInterceptorsOff} to disable strategy interceptors
  TioStrategyIntf = class abstract
  protected
    // ---------- Begin intercepted methods (StrategyInterceptors) ----------
    class procedure _DoPersistObject(const AObj: TObject; const ARelationPropertyName: String; const ARelationOID: Integer; const ABlindInsert: Boolean;
      const AMasterBSPersistence: TioBSPersistence; const AMasterPropertyName, AMasterPropertyPath: String); virtual; abstract;
    class procedure _DoPersistList(const AList: TObject; const ARelationPropertyName: String; const ARelationOID: Integer; const ABlindInsert: Boolean;
      const AMasterBSPersistence: TioBSPersistence; const AMasterPropertyName, AMasterPropertyPath: String); virtual; abstract;
    class procedure _DoDeleteObject(const AObj: TObject); virtual; abstract;
    class procedure _DoDeleteList(const AList: TObject); virtual; abstract;
    class procedure _DoLoadList(const AWhere: IioWhere; const AList: TObject); virtual; abstract;
    class function _DoLoadObject(const AWhere: IioWhere; const AObj: TObject): TObject; virtual; abstract;
    // ---------- End intercepted methods (StrategyInterceptors) ----------
  public
    class procedure StartTransaction(const AConnectionName: String); virtual; abstract;
    class procedure CommitTransaction(const AConnectionName: String); virtual; abstract;
    class procedure RollbackTransaction(const AConnectionName: String); virtual; abstract;
    class function InTransaction(const AConnectionName: String): Boolean; virtual; abstract;
    class procedure Delete(const AWhere: IioWhere); virtual; abstract;
    class function LoadObjectByClassOnly(const AWhere: IioWhere; const AObj: TObject): TObject; virtual; abstract;
    class procedure LoadDataSet(const AWhere: IioWhere; const ADestDataSet: TFDDataSet); virtual; abstract;
    class function Count(const AWhere: IioWhere): Integer; virtual; abstract;
    // SQLDestinations
    class procedure SQLDest_LoadDataSet(const ASQLDestination: IioSQLDestination; const ADestDataSet: TFDDataSet); virtual; abstract;
    class procedure SQLDest_Execute(const ASQLDestination: IioSQLDestination); virtual; abstract;
    // ---------- Begin intercepted methods (StrategyInterceptors) ----------
    class procedure PersistObject(const AObj: TObject; const ARelationPropertyName: String; const ARelationOID: Integer; const ABlindInsert: Boolean;
      const AMasterBSPersistence: TioBSPersistence; const AMasterPropertyName, AMasterPropertyPath: String);
    class procedure PersistList(const AList: TObject; const ARelationPropertyName: String; const ARelationOID: Integer; const ABlindInsert: Boolean;
      const AMasterBSPersistence: TioBSPersistence; const AMasterPropertyName, AMasterPropertyPath: String);
    class procedure DeleteObject(const AObj: TObject);
    class procedure DeleteList(const AList: TObject);
    class procedure LoadList(const AWhere: IioWhere; const AList: TObject);
    class function LoadObject(const AWhere: IioWhere; const AObj: TObject): TObject;
    // ---------- End intercepted methods (StrategyInterceptors) ----------
  end;



implementation

uses
  iORM.Interceptor.Strategy.Register

  ;


{ TioStrategyIntf }

class procedure TioStrategyIntf.DeleteList(const AList: TObject);
{$IFNDEF ioStrategyInterceptorsOff}
var
  LDone: Boolean;
{$ENDIF}
begin
{$IFNDEF ioStrategyInterceptorsOff}
  LDone := False;
  TioStrategyInterceptorRegister.BeforeDeleteList(AList, LDone);
  if LDone then
    Exit;
{$ENDIF}
  _DoDeleteList(AList);
{$IFNDEF ioStrategyInterceptorsOff}
  TioStrategyInterceptorRegister.AfterDeleteList(AList);
{$ENDIF}
end;

class procedure TioStrategyIntf.DeleteObject(const AObj: TObject);
{$IFNDEF ioStrategyInterceptorsOff}
var
  LDone: Boolean;
{$ENDIF}
begin
{$IFNDEF ioStrategyInterceptorsOff}
  LDone := False;
  TioStrategyInterceptorRegister.BeforeDeleteObject(AObj, LDone);
  if LDone then
    Exit;
{$ENDIF}
  _DoDeleteObject(AObj);
{$IFNDEF ioStrategyInterceptorsOff}
  TioStrategyInterceptorRegister.AfterDeleteObject(AObj);
{$ENDIF}
end;

class procedure TioStrategyIntf.LoadList(const AWhere: IioWhere; const AList: TObject);
{$IFNDEF ioStrategyInterceptorsOff}
var
  LDone: Boolean;
{$ENDIF}
begin
{$IFNDEF ioStrategyInterceptorsOff}
  LDone := False;
  TioStrategyInterceptorRegister.BeforeLoadList(AWhere, AList, LDone);
  if LDone then
    Exit;
{$ENDIF}
  _DoLoadList(AWhere, AList);
{$IFNDEF ioStrategyInterceptorsOff}
  TioStrategyInterceptorRegister.AfterLoadList(AWhere, AList);
{$ENDIF}
end;

class function TioStrategyIntf.LoadObject(const AWhere: IioWhere; const AObj: TObject): TObject;
{$IFNDEF ioStrategyInterceptorsOff}
var
  LDone: Boolean;
{$ENDIF}
begin
  Result := AObj;
{$IFNDEF ioStrategyInterceptorsOff}
  LDone := False;
  Result := TioStrategyInterceptorRegister.BeforeLoadObject(AWhere, Result, LDone);
  if LDone then
    Exit;
{$ENDIF}
  Result := _DoLoadObject(AWhere, Result);
{$IFNDEF ioStrategyInterceptorsOff}
  Result := TioStrategyInterceptorRegister.AfterLoadObject(AWhere, Result);
{$ENDIF}
end;

class procedure TioStrategyIntf.PersistList(const AList: TObject; const ARelationPropertyName: String; const ARelationOID: Integer; const ABlindInsert: Boolean;
  const AMasterBSPersistence: TioBSPersistence; const AMasterPropertyName, AMasterPropertyPath: String);
{$IFNDEF ioStrategyInterceptorsOff}
var
  LDone: Boolean;
{$ENDIF}
begin
{$IFNDEF ioStrategyInterceptorsOff}
  LDone := False;
  TioStrategyInterceptorRegister.BeforePersistList(AList, LDone);
  if LDone then
    Exit;
{$ENDIF}
  _DoPersistList(AList, ARelationPropertyName, ARelationOID, ABlindInsert, AMasterBSPersistence, AMasterPropertyName, AMasterPropertyPath);
{$IFNDEF ioStrategyInterceptorsOff}
  TioStrategyInterceptorRegister.AfterPersistList(AList);
{$ENDIF}
end;

class procedure TioStrategyIntf.PersistObject(const AObj: TObject; const ARelationPropertyName: String; const ARelationOID: Integer;
  const ABlindInsert: Boolean; const AMasterBSPersistence: TioBSPersistence; const AMasterPropertyName, AMasterPropertyPath: String);
{$IFNDEF ioStrategyInterceptorsOff}
var
  LDone: Boolean;
{$ENDIF}
begin
{$IFNDEF ioStrategyInterceptorsOff}
  LDone := False;
  TioStrategyInterceptorRegister.BeforePersistObject(AObj, LDone);
  if LDone then
    Exit;
{$ENDIF}
  _DoPersistObject(AObj, ARelationPropertyName, ARelationOID, ABlindInsert, AMasterBSPersistence, AMasterPropertyName, AMasterPropertyPath);
{$IFNDEF ioStrategyInterceptorsOff}
  TioStrategyInterceptorRegister.AfterPersistObject(AObj);
{$ENDIF}
end;

end.
