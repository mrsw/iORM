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
unit iORM.DB.AccessLayer.FireDAC.Connection;

interface
{$I ioGlobalDef.inc}   // iORM global definitions

uses
  FireDAC.Comp.UI,

  iORM.DB.Connection,
  iORM.DB.Interfaces,
  iORM.DB.QueryContainer.Interfaces,
  iORM.DB.ConnectionInfo.Interfaces

  ;

type

  // FireDAC-specific connection: adds the FireDAC wait-cursor UI provider on
  // top of the otherwise generic TioConnectionDB - see NewConnection in
  // TioFireDACAccessLayer.
  TioFireDACConnectionDB = class(TioConnectionDB)
  strict private
    FFDGUIxWaitCursor: TFDGUIxWaitCursor;
  public
    constructor Create(const AConnection: TioInternalSqlConnection; const AQueryContainer: IioQueryContainer; const AConnectionInfo: IioDBConnectionInfo);
    destructor Destroy; override;
  end;

implementation

{ TioFireDACConnectionDB }

constructor TioFireDACConnectionDB.Create(const AConnection: TioInternalSqlConnection; const AQueryContainer: IioQueryContainer; const AConnectionInfo: IioDBConnectionInfo);
begin
  inherited Create(AConnection, AQueryContainer, AConnectionInfo);
  FFDGUIxWaitCursor := TFDGUIxWaitCursor.Create(nil);

{$IFDEF CONSOLE}
  FFDGUIxWaitCursor.Provider := 'Console';
{$ELSE}
  {$IFDEF FRAMEWORK_VCL}
    FFDGUIxWaitCursor.Provider := 'Forms';
  {$ENDIF}
  {$IFDEF FRAMEWORK_FMX}
    FFDGUIxWaitCursor.Provider := 'FMX';
  {$ENDIF}
{$ENDIF}
end;

destructor TioFireDACConnectionDB.Destroy;
begin
  FFDGUIxWaitCursor.Free;
  inherited;
end;

end.
