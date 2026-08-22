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
unit iORM.DB.AccessLayer.FireDAC.ConnectionDefs;

interface

uses
  iORM.DB.AccessLayer.FireDAC.ConnectionDef.Interfaces

  ;

type

  // Owns the native FDManager.ConnectionDefs registry - entirely private to
  // the FireDAC package, the core never sees or calls this.
  TioFireDACConnectionDefs = class
  public
    class function NewConnectionDef(const AConnectionName: String; const APooled: Boolean): IIoConnectionDef;
    class function GetConnectionDefByName(const AConnectionName: String): IIoConnectionDef;
  end;

implementation

uses
  System.SysUtils,
  FireDAC.Comp.Client,

  iORM.Exceptions

  ;

{ TioFireDACConnectionDefs }

class function TioFireDACConnectionDefs.GetConnectionDefByName(const AConnectionName: String): IIoConnectionDef;
begin
  Result := FDManager.ConnectionDefs.FindConnectionDef(AConnectionName);
  if not Assigned(Result) then
    raise EioGenericException.Create(ClassName, 'GetConnectionDefByName', Format('ConnectionDef "%s" not found.', [AConnectionName]));
end;

class function TioFireDACConnectionDefs.NewConnectionDef(const AConnectionName: String; const APooled: Boolean): IIoConnectionDef;
begin
  Result := FDManager.ConnectionDefs.FindConnectionDef(AConnectionName);
  if not Assigned(Result) then
    Result := FDManager.ConnectionDefs.AddConnectionDef;
  Result.Name := AConnectionName;
  Result.Params.Pooled := APooled;
end;

initialization

// NB: to avoid the FireDAC WaitCursor error
FDManager.SilentMode := True;

end.
