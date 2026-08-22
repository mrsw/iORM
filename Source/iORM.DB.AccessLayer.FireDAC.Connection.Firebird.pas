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
unit iORM.DB.AccessLayer.FireDAC.Connection.Firebird;

interface

uses
  iORM.DB.AccessLayer.FireDAC.Connection

  ;

type

  // Firebird-specific "probe" connection: DatabaseExists/CreateDatabase attempt
  // the FireDAC-native open themselves (guarded), instead of relying on an
  // already-successfully-opened connection - see TioFireDACAccessLayer.NewProbeConnection.
  TioFireDACFirebirdConnection = class(TioFireDACConnectionDB)
  public
    function DatabaseExists: Boolean; override;
    procedure CreateDatabase; override;
  end;

implementation

uses
  iORM.DB.AccessLayer.FireDAC.ConnectionDefs,
  iORM.DB.AccessLayer.FireDAC.ConnectionDef.Interfaces

  ;

{ TioFireDACFirebirdConnection }

procedure TioFireDACFirebirdConnection.CreateDatabase;
var
  LConnectionDef: IIoConnectionDef;
  LOldOpenMode: string;
begin
  LConnectionDef := TioFireDACConnectionDefs.GetConnectionDefByName(GetConnection.ConnectionDefName);
  LOldOpenMode := LConnectionDef.Params.Values['OpenMode'];
  try
    LConnectionDef.Params.Values['OpenMode'] := 'Create';
    GetConnection.Open;
  finally
    LConnectionDef.Params.Values['OpenMode'] := LOldOpenMode;
  end;
end;

function TioFireDACFirebirdConnection.DatabaseExists: Boolean;
var
  LConnectionDef: IIoConnectionDef;
  LOldOpenMode: string;
begin
  LConnectionDef := TioFireDACConnectionDefs.GetConnectionDefByName(GetConnection.ConnectionDefName);
  LOldOpenMode := LConnectionDef.Params.Values['OpenMode'];
  try
    LConnectionDef.Params.Values['OpenMode'] := 'Open';
    try
      GetConnection.Open;
      Result := True;
    except
      Result := False;
    end;
  finally
    LConnectionDef.Params.Values['OpenMode'] := LOldOpenMode;
  end;
end;

end.
