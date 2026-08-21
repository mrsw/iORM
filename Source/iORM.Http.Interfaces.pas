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
unit iORM.Http.Interfaces;

interface

uses
  System.Classes,
  System.JSON,
  iORM.CommonTypes,
  iORM.DB.SQL.Destination.Interfaces,
  iORM.Where.Interfaces

  ;

const

  HTTP_METHOD_NAME_COUNT = 'Count';
  HTTP_METHOD_NAME_DELETE = 'Delete';
  HTTP_METHOD_NAME_DELETELIST = 'DeleteList';
  HTTP_METHOD_NAME_DELETEOBJECT = 'DeleteObject';
  HTTP_METHOD_NAME_DOSYNCHRONIZATION = 'DoSynchronization';
  HTTP_METHOD_NAME_LOADDATASET = 'LoadDataSet';
  HTTP_METHOD_NAME_LOADLIST = 'LoadList';
  HTTP_METHOD_NAME_LOADOBJECT = 'LoadObject';
  HTTP_METHOD_NAME_MAX = 'Max';
  HTTP_METHOD_NAME_MIN = 'Min';
  HTTP_METHOD_NAME_PERSISTLIST = 'PersistList';
  HTTP_METHOD_NAME_PERSISTOBJECT = 'PersistObject';
  HTTP_METHOD_NAME_SQLDESTEXECUTE = 'SQLDestExecute';
  HTTP_METHOD_NAME_SQLDESTLOADDATASET = 'SQLDestLoadDataSet';
  HTTP_METHOD_NAME_TEST = 'Test';

type
  IioHttpRequestBody = interface
    ['{83DE9ECE-47EA-4814-B40E-3E39FAA210A2}']
    procedure Clear;
    function ToJSONText: String;
    // BlindLevel
    procedure SetBlindLevel(const Value: Byte);
    function GetBlindLevel: Byte;
    property BlindLevel: Byte read GetBlindLevel write SetBlindLevel;
    // IntentType
    procedure SetIntentType(const Value: TioPersistenceIntentType);
    function GetIntentType: TioPersistenceIntentType;
    property IntentType: TioPersistenceIntentType read GetIntentType write SetIntentType;
    // JSONDataValue
    procedure SetJSONDataValue(const Value: TJSONValue);
    function GetJSONDataValue: TJSONValue;
    property JSONDataValue: TJSONValue read GetJSONDataValue write SetJSONDataValue;
    // JSONDataValueAsObject
    procedure SetJSONDataValueAsObject(const AObj: TObject);
    function GetJSONDataValueAsObject: TObject;
    property JSONDataValueAsObject: TObject read GetJSONDataValueAsObject write SetJSONDataValueAsObject;
    // MethodName
    procedure SetMethodName(const Value: String);
    function GetMethodName: String;
    property MethodName: String read GetMethodName write SetMethodName;
    // RelationOID
    procedure SetRelationOID(const Value: Integer);
    function GetRelationOID: Integer;
    property RelationOID: Integer read GetRelationOID write SetRelationOID;
    // RelationPropertyName
    procedure SetRelationPropertyName(const Value: String);
    function GetRelationPropertyName: String;
    property RelationPropertyName: String read GetRelationPropertyName write SetRelationPropertyName;
    // SQLDestination
    procedure SetSQLDestination(const Value: IioSQLDestination);
    function GetSQLDestination: IioSQLDestination;
    property SQLDestination: IioSQLDestination read GetSQLDestination write SetSQLDestination;
    // UserID
    procedure SetUserID(const Value: Integer);
    function GetUserID: Integer;
    property UserID: Integer read GetUserID write SetUserID;
    // UserName
    procedure SetUserName(const Value: String);
    function GetUserName: String;
    property UserName: String read GetUserName write SetUserName;
    // UserToken
    procedure SetUserToken(const Value: String);
    function GetUserToken: String;
    property UserToken: String read GetUserToken write SetUserToken;
    // Where
    procedure SetWhere(const Value: IioWhere);
    function GetWhere: IioWhere;
    property Where: IioWhere read GetWhere write SetWhere;
  end;

  IioHttpResponseBody = interface
    ['{E5A14525-308F-4877-99B7-C270D691FC6D}']
    function ExceptionOccurred: Boolean;
    function ToJSONText: String;
    // ExceptionClassName
    procedure SetExceptionClassName(const Value: String);
    function GetExceptionClassName: String;
    property ExceptionClassName: String read GetExceptionClassName write SetExceptionClassName;
    // ExceptionMessage
    procedure SetExceptionMessage(const Value: String);
    function GetExceptionMessage: String;
    property ExceptionMessage: String read GetExceptionMessage write SetExceptionMessage;
    // JSONDataValue
    procedure SetJSONDataValue(const Value: TJSONValue);
    function GetJSONDataValue: TJSONValue;
    property JSONDataValue: TJSONValue read GetJSONDataValue write SetJSONDataValue;
    // JSONDataValueAsObject
    procedure SetJSONDataValueAsObject(const AObj: TObject);
    function GetJSONDataValueAsObject: TObject;
    property JSONDataValueAsObject: TObject read GetJSONDataValueAsObject write SetJSONDataValueAsObject;
    // Stream
    function GetStream: TStream;
    property Stream: TStream read GetStream;
  end;

implementation

end.
